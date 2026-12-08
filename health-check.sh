#!/usr/bin/env bash
# =============================================================
# Sentinel-X V4.0 健康检查脚本
#
# 检查项：容器状态（7 个服务）、后端健康接口、前端 HTTPS、
#         AI 中台内部健康接口、MySQL / Redis 可用性
# 输出：逐项 PASS/FAIL + 汇总；存在 FAIL 时退出码为 1
# 用法：./health-check.sh
# =============================================================
set -u

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

GREEN='\033[32m'; RED='\033[31m'; YELLOW='\033[33m'; NC='\033[0m'
PASS=0; FAIL=0; WARN=0

ok(){ echo -e "${GREEN}[PASS]${NC} $*"; PASS=$((PASS+1)); }
bad(){ echo -e "${RED}[FAIL]${NC} $*"; FAIL=$((FAIL+1)); }
wm(){ echo -e "${YELLOW}[WARN]${NC} $*"; WARN=$((WARN+1)); }

if docker compose version >/dev/null 2>&1; then COMPOSE=(docker compose); else COMPOSE=(docker-compose); fi

# ---------------- 1. 容器状态 ----------------
echo "---- 容器状态 ----"
for item in "aias-mysql:health" "aias-redis:health" "aias-rabbitmq:health" \
            "aias-backend:health" "aias-ai:running" "aias-engine:running" "aias-frontend:running"; do
  name="${item%%:*}"; want="${item##*:}"
  state="$(docker inspect -f '{{.State.Status}}' "$name" 2>/dev/null || echo missing)"
  health="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{end}}' "$name" 2>/dev/null || echo '')"
  if [ "$state" = "running" ] && { [ -z "$health" ] || [ "$health" = "healthy" ] || [ "$want" = "running" ]; }; then
    ok "$name 运行中${health:+（$health）}"
  elif [ "$state" = "running" ]; then
    wm "$name 运行中但未 healthy（当前: $health），启动中或异常，稍后重试"
  else
    bad "$name 状态异常（$state）"
  fi
done

# ---------------- 2. 服务接口 ----------------
echo "---- 服务接口 ----"
# backend 宿主机端口：compose 里是 127.0.0.1:18082->8080，旧版写死 8080 会一直 FAIL
# 取值顺序：BACKEND_PORT 环境变量 > .env 的 BACKEND_PORT > docker 实际映射 > 18082
if [ -z "${BACKEND_PORT:-}" ] && [ -f .env ]; then
  BACKEND_PORT="$(grep -E '^BACKEND_PORT=' .env 2>/dev/null | head -n1 | cut -d= -f2- | tr -d '\r')"
fi
if [ -z "${BACKEND_PORT:-}" ]; then
  BACKEND_PORT="$(docker port aias-backend 8080/tcp 2>/dev/null | head -n1 | sed -n 's/.*:\([0-9][0-9]*\)$/\1/p')"
fi
BACKEND_PORT="${BACKEND_PORT:-18082}"
if command -v curl >/dev/null 2>&1; then
  body="$(curl -fsS --max-time 10 "http://127.0.0.1:${BACKEND_PORT}/actuator/health" 2>/dev/null || true)"
  if echo "$body" | grep -q '"status":"UP"'; then
    ok "backend  /actuator/health = UP（127.0.0.1:${BACKEND_PORT}）"
  else
    bad "backend  /actuator/health 无响应或非 UP（127.0.0.1:${BACKEND_PORT}）"
  fi

  code="$(curl -ks -o /dev/null -w '%{http_code}' --max-time 10 https://localhost/ 2>/dev/null || true)"
  if [ "${code:-000}" = "200" ] || [ "${code:-000}" = "301" ] || [ "${code:-000}" = "302" ]; then
    ok "frontend https://localhost -> HTTP $code"
  else
    bad "frontend https://localhost 异常（HTTP $code）"
  fi

  if docker exec aias-backend curl -fsS --max-time 10 http://ai-platform:8100/health >/dev/null 2>&1; then
    ok "ai-platform /health（经内网探测）= UP"
  else
    wm "ai-platform /health 无法探测（AI 未启动或容器内无 curl；不影响主流程）"
  fi
else
  wm "宿主机未安装 curl，跳过 HTTP 探测"
fi

# ---------------- 3. 数据服务 ----------------
echo "---- 数据服务 ----"
if docker exec aias-mysql sh -c 'mysqladmin ping -h localhost -uroot -p"$MYSQL_ROOT_PASSWORD" --silent' >/dev/null 2>&1; then
  ok "MySQL ping 正常"
else
  bad "MySQL ping 失败"
fi

# Redis 密码经 REDISCLI_AUTH 环境变量注入容器（不落命令行、不写入文件）
REDIS_PW_FROM_ENV="${REDIS_PASSWORD:-}"
if [ -z "$REDIS_PW_FROM_ENV" ] && [ -f .env ]; then
  REDIS_PW_FROM_ENV="$(grep -E '^REDIS_PASSWORD=' .env | head -n1 | cut -d= -f2-)"
fi
if [ -n "$REDIS_PW_FROM_ENV" ] \
  && docker exec -e REDISCLI_AUTH="$REDIS_PW_FROM_ENV" aias-redis redis-cli ping 2>/dev/null | grep -q PONG; then
  ok "Redis ping 正常"
else
  bad "Redis ping 失败"
fi
unset REDIS_PW_FROM_ENV

# ---------------- 汇总 ----------------
echo "---------------------------------"
if [ "$FAIL" -gt 0 ]; then
  echo -e "结果: ${RED}FAIL${NC}（通过 $PASS / 失败 $FAIL / 警告 $WARN）"
  echo "排查提示: $COMPOSE ps ; $COMPOSE logs --tail=100 <服务名>"
  exit 1
elif [ "$WARN" -gt 0 ]; then
  echo -e "结果: ${YELLOW}PASS（含警告）${NC}（通过 $PASS / 失败 $FAIL / 警告 $WARN）"
  exit 0
else
  echo -e "结果: ${GREEN}PASS${NC}（通过 $PASS / 失败 $FAIL / 警告 $WARN）"
  exit 0
fi
