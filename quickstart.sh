#!/usr/bin/env bash
# =============================================================
# Sentinel-X 6.0 一键启动（Linux / macOS / WSL）
#
# 用法：
#   ./quickstart.sh              # 零配置：生成 .env、构建并启动
#   ./quickstart.sh --no-build   # 跳过构建
#   ./quickstart.sh --down       # 停止（保留数据卷）
#   ./quickstart.sh --reset      # 停止并删除数据卷（危险）
# =============================================================
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

RED='\033[31m'; GREEN='\033[32m'; YELLOW='\033[33m'; CYAN='\033[36m'; NC='\033[0m'
info(){ echo -e "${GREEN}[quickstart]${NC} $*"; }
warn(){ echo -e "${YELLOW}[quickstart]${NC} $*"; }
die(){ echo -e "${RED}[quickstart][ERROR]${NC} $*" >&2; exit 1; }

MODE="${1:-}"
if ! command -v docker >/dev/null 2>&1; then
  die "未找到 docker，请先安装 Docker Engine / Docker Desktop。"
fi
docker info >/dev/null 2>&1 || die "Docker 未运行。"
docker compose version >/dev/null 2>&1 || die "未找到 docker compose v2。"

if [ "$MODE" = "--reset" ]; then
  warn "即将删除所有数据卷（数据库/Redis/MQ/Qdrant），不可恢复。"
  read -r -p "输入 YES 继续: " ans
  [ "$ans" = "YES" ] || die "已取消。"
  docker compose down -v
  info "已停止并删除数据卷。"
  exit 0
fi
if [ "$MODE" = "--down" ]; then
  docker compose down
  info "已停止（数据卷保留）。"
  exit 0
fi

rand_hex(){ openssl rand -hex "$1"; }

SOURCE_DIR_VALUE=""
if [ -d "../AIAS/backend" ]; then
  SOURCE_DIR_VALUE="../AIAS"
elif [ -d "../projects/AIAS/backend" ]; then
  SOURCE_DIR_VALUE="../projects/AIAS"
else
  warn "未在相邻目录找到 AIAS 源码，请设置 SOURCE_DIR 或写入 .env。"
fi

ADMIN_PASSWORD=""
if [ -f .env ]; then
  info "检测到已有 .env，复用（不覆盖）。"
  ADMIN_PASSWORD="$(grep -E '^ADMIN_PASSWORD=' .env | head -1 | cut -d= -f2- || true)"
else
  info "生成随机密钥与密码..."
  ADMIN_PASSWORD="$(openssl rand -base64 18 2>/dev/null | tr -d '\n' || rand_hex 24)"
  cat > .env <<EOF
# AIAS 8.0 自动生成（quickstart.sh）
TZ=Asia/Shanghai
MYSQL_ROOT_PASSWORD=$(rand_hex 24)
MYSQL_DATABASE=sentinel_x
MYSQL_USER=sentinel
MYSQL_PASSWORD=$(rand_hex 24)
REDIS_PASSWORD=$(rand_hex 24)
RABBITMQ_DEFAULT_USER=sentinel
RABBITMQ_DEFAULT_PASS=$(rand_hex 24)
RABBITMQ_DEFAULT_VHOST=/
JWT_SECRET=$(rand_hex 64)
JWT_ACCESS_EXPIRE=1800000
JWT_REFRESH_EXPIRE=604800000
CORS_ALLOWED_ORIGINS=https://localhost,http://localhost,http://localhost:3000
ADMIN_PASSWORD=${ADMIN_PASSWORD}
AI_CONFIG_ENCRYPT_KEY=$(rand_hex 32)
INTERNAL_API_TOKEN=$(rand_hex 32)
AI_REQUIRE_INTERNAL_TOKEN=1
AI_SERVICE_URL=http://ai-platform:8100
DEEPSEEK_API_KEY=
OPENAI_API_KEY=
SOURCE_DIR=${SOURCE_DIR_VALUE}
EOF
  info "已生成 .env"
fi

if [ "$MODE" = "--no-build" ]; then
  info "跳过构建，直接启动现有镜像..."
  docker compose up -d --remove-orphans
else
  info "构建镜像（首次约 10-30 分钟）..."
  docker compose build
  docker compose up -d --remove-orphans
fi

info "等待 backend 健康检查（最多 4 分钟）..."
healthy=0
for i in $(seq 1 48); do
  sleep 5
  status="$(docker inspect -f '{{.State.Health.Status}}' aias-backend 2>/dev/null || echo unknown)"
  if [ "$status" = "healthy" ]; then healthy=1; break; fi
  if [ $((i % 6)) -eq 0 ]; then info "  ... backend: $status"; fi
done
[ "$healthy" = "1" ] || warn "backend 未在预期时间 healthy，请查看：docker compose logs backend --tail=200"

echo ""
echo -e "${CYAN}============================================================${NC}"
echo -e " ${GREEN}Sentinel-X 已启动${NC}"
echo "   URL:    https://localhost"
echo "   账号:   admin"
[ -n "$ADMIN_PASSWORD" ] && echo -e "   密码:   ${YELLOW}${ADMIN_PASSWORD}${NC}"
echo "   健康:   https://localhost/api/actuator/health（经 nginx 代理）"
echo -e "${CYAN}============================================================${NC}"
echo ""
echo "常用命令："
echo "  docker compose ps"
echo "  docker compose logs -f backend"
echo "  ./quickstart.sh --down"
