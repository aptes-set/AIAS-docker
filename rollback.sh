#!/usr/bin/env bash
# =============================================================
# Sentinel-X V4.0 回滚脚本
#
# 能力：停止服务 -> 恢复上一版本（镜像/源码） -> 恢复数据库
#       -> 恢复配置 -> 重新启动并健康检查
#
# 依据 deploy.sh 写入的 backups/last-deploy.env 快照执行；
# 也可用参数指定回滚目标。
#
# 用法：
#   ./rollback.sh                  # 交互式回滚到上一版本
#   ./rollback.sh --yes            # 跳过确认（CI 场景）
#   ./rollback.sh --db-only        # 仅恢复数据库
#   ./rollback.sh --images-only    # 仅恢复镜像与源码版本
#   ./rollback.sh --config-only    # 仅恢复 .env 配置
# =============================================================
set -euo pipefail

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

RED='\033[31m'; GREEN='\033[32m'; YELLOW='\033[33m'; CYAN='\033[36m'; NC='\033[0m'
info(){ echo -e "${GREEN}[rollback]${NC} $*"; }
warn(){ echo -e "${YELLOW}[rollback]${NC} $*"; }
die(){ echo -e "${RED}[rollback][错误]${NC} $*" >&2; exit 1; }
step(){ echo -e "\n${CYAN}========== $* ==========${NC}"; }

MODE="all"; ASSUME_YES="no"
for arg in "$@"; do
  case "$arg" in
    --yes) ASSUME_YES="yes" ;;
    --db-only|--images-only|--config-only) MODE="${arg#--}"; MODE="${MODE%-only}" ;;
    *) die "未知参数: $arg（支持 --yes / --db-only / --images-only / --config-only）" ;;
  esac
done

SNAPSHOT_FILE="${SNAPSHOT_FILE:-backups/last-deploy.env}"

# 部署快照由 deploy.sh 在升级前写入。缺失时给出可读原因与下一步，而不是直接崩。
if [ ! -e "$SNAPSHOT_FILE" ]; then
  echo -e "${RED}[rollback][错误]${NC} 未找到部署快照：$SNAPSHOT_FILE" >&2
  echo "可能原因：" >&2
  echo "  1) 还没用 deploy.sh 完成过部署（快照只在升级流程里写入 backups/last-deploy.env）" >&2
  echo "  2) backups/ 被手工清理，或当前目录不是部署仓库根目录（本脚本会在自己所在目录执行）" >&2
  echo "下一步（任选其一）：" >&2
  echo "  a) 先看现有备份：ls -1t backups/ 2>/dev/null ; ls -1t backups/db/pre_upgrade_*.sql.gz 2>/dev/null" >&2
  echo "  b) 只回滚数据库（不需要快照）：" >&2
  echo "     gunzip -c backups/db/pre_upgrade_*.sql.gz | docker exec -i ${MYSQL_CONTAINER:-aias-mysql} sh -c 'exec mysql --default-character-set=utf8mb4 -uroot -p\"\$MYSQL_ROOT_PASSWORD\" \"\$MYSQL_DATABASE\"'" >&2
  echo "  c) 只回滚配置（不需要快照）：cp .env.bak-<时间戳> .env" >&2
  echo "  d) 重新执行一次 ./deploy.sh 生成新快照，再运行本脚本" >&2
  exit 1
fi
if [ ! -r "$SNAPSHOT_FILE" ]; then
  echo -e "${RED}[rollback][错误]${NC} 部署快照不可读：$SNAPSHOT_FILE（检查文件权限）" >&2
  exit 1
fi

# 快照可能是 Windows 侧写入的 CRLF，先规范化再 source（否则值尾部带 \r，容器名/路径全失效）
# 用 cmp 做字节级比较：Git Bash 的 grep 会按文本模式吞掉 \r，检测不可靠
SNAPSHOT_SRC="$SNAPSHOT_FILE"
CLEAN_SNAPSHOT=""
CLEAN_TMP="$(mktemp)"
tr -d '\r' < "$SNAPSHOT_FILE" > "$CLEAN_TMP"
if cmp -s "$CLEAN_TMP" "$SNAPSHOT_FILE"; then
  rm -f "$CLEAN_TMP"
else
  CLEAN_SNAPSHOT="$CLEAN_TMP"
  SNAPSHOT_SRC="$CLEAN_TMP"
  warn "部署快照含 CRLF 行尾（Windows 写入），已按 LF 解析"
fi
if ! . "$SNAPSHOT_SRC"; then
  if [ -n "$CLEAN_SNAPSHOT" ]; then rm -f "$CLEAN_SNAPSHOT"; fi
  echo -e "${RED}[rollback][错误]${NC} 解析部署快照失败：$SNAPSHOT_FILE" >&2
  echo "快照应为 KEY=VALUE 形式的 shell 片段，可用 cat $SNAPSHOT_FILE 检查内容。" >&2
  exit 1
fi
if [ -n "$CLEAN_SNAPSHOT" ]; then rm -f "$CLEAN_SNAPSHOT"; fi

SNAPSHOT_FILE="${SNAPSHOT_FILE:-backups/last-deploy.env}"
ROLLBACK_IMAGE_TAG="${ROLLBACK_IMAGE_TAG:-}"
SOURCE_COMMIT="${SOURCE_COMMIT:-}"
SOURCE_DIR="${SOURCE_DIR:-../AIAS}"
# 容器名以 .env / 环境变量为准，默认 aias-mysql（老部署可用 MYSQL_CONTAINER 覆盖）
MYSQL_CONTAINER="${MYSQL_CONTAINER:-aias-mysql}"

if [ -z "${DEPLOY_TIME:-}" ] && [ -z "$ROLLBACK_IMAGE_TAG" ] && [ -z "$SOURCE_COMMIT" ]; then
  warn "部署快照缺少 DEPLOY_TIME / ROLLBACK_IMAGE_TAG / SOURCE_COMMIT，本次只能覆盖数据库与配置"
fi

echo "---------------------------------------------"
echo " 部署时间        : ${DEPLOY_TIME:-unknown}"
echo " 回滚镜像标签    : ${ROLLBACK_IMAGE_TAG:-（无，将仅回滚数据库/配置）}"
echo " 源码版本(将切回): ${SOURCE_COMMIT:-unknown}"
echo " 源码目录        : ${SOURCE_DIR}"
echo " 快照文件        : ${SNAPSHOT_FILE}"
echo " 回滚模式        : $MODE"
echo "---------------------------------------------"

ENV_BACKUP="$(ls -1t .env.bak-* 2>/dev/null | head -n1 || true)"
DB_BACKUP="$(ls -1t backups/db/pre_upgrade_*.sql.gz 2>/dev/null | head -n1 || true)"
echo " 可用 .env 备份  : ${ENV_BACKUP:-无}"
echo " 可用数据库备份  : ${DB_BACKUP:-无}"
echo "---------------------------------------------"

if [ "$ASSUME_YES" != "yes" ]; then
  read -r -p "确认回滚？该操作会用备份覆盖当前数据库/配置。[y/N] " ans
  case "$ans" in [yY]|[yY][eE][sS]) : ;; *) die "已取消回滚" ;; esac
fi

# ---------------- 1. 停止服务 ----------------
if docker compose version >/dev/null 2>&1; then COMPOSE=(docker compose); else COMPOSE=(docker-compose); fi

step "1/5 停止应用服务"
"$COMPOSE" stop backend ai-platform engine frontend 2>/dev/null || warn "部分服务停止失败（可能未运行）"
info "应用服务已停止（MySQL/Redis/RabbitMQ 保持运行以执行恢复）"

# ---------------- 2. 恢复数据库 ----------------
if [ "$MODE" = "all" ] || [ "$MODE" = "db" ]; then
  step "2/5 恢复数据库"
  if [ -z "${DB_BACKUP:-}" ]; then
    warn "没有可用的数据库备份，跳过数据库恢复"
  else
    [ -f .env ] || die "缺少 .env（数据库恢复需要 MYSQL_DATABASE / MYSQL_ROOT_PASSWORD）；先 cp .env.example .env 并填写后重试"
    set -a; . ./.env; set +a
    # 回滚前先对当前库做安全快照，回滚失败可反向恢复
    SAFE_DUMP="backups/db/pre_rollback_$(date +%Y%m%d_%H%M%S).sql.gz"
    if docker inspect -f '{{.State.Running}}' "$MYSQL_CONTAINER" 2>/dev/null | grep -q true; then
      docker exec "$MYSQL_CONTAINER" sh -c 'exec mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --single-transaction --routines --triggers --default-character-set=utf8mb4 --databases "$MYSQL_DATABASE"' 2>/dev/null | gzip > "$SAFE_DUMP" \
        && info "当前数据库已安全快照 -> $SAFE_DUMP"
    else
      warn "MySQL 未运行，先启动以执行恢复"
      "$COMPOSE" up -d mysql
      sleep 20
    fi
    info "正在恢复数据库备份: $DB_BACKUP"
    gunzip -c "$DB_BACKUP" | docker exec -i "$MYSQL_CONTAINER" sh -c 'exec mysql --default-character-set=utf8mb4 -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE"' \
      && info "数据库恢复完成" \
      || die "数据库恢复失败，可使用 $SAFE_DUMP 反向恢复当前状态"
    unset MYSQL_ROOT_PASSWORD MYSQL_PASSWORD REDIS_PASSWORD RABBITMQ_DEFAULT_PASS JWT_SECRET ADMIN_PASSWORD ADMIN_PASSWORD_HASH
  fi
else
  step "2/5 恢复数据库（跳过）"
fi

# ---------------- 3. 恢复镜像与源码版本 ----------------
if [ "$MODE" = "all" ] || [ "$MODE" = "images" ]; then
  step "3/5 恢复镜像与源码版本"
  if [ -n "$ROLLBACK_IMAGE_TAG" ]; then
    RESTORED=0
    for svc in backend engine ai-platform frontend; do
      if docker image inspect "aias/$svc:$ROLLBACK_IMAGE_TAG" >/dev/null 2>&1; then
        docker tag "aias/$svc:$ROLLBACK_IMAGE_TAG" "aias/$svc:7.0" && RESTORED=1
      else
        warn "镜像 aias/$svc:$ROLLBACK_IMAGE_TAG 不存在（首次部署前无旧版本），跳过"
      fi
    done
    [ "$RESTORED" -eq 1 ] && info "镜像已回滚到标签 $ROLLBACK_IMAGE_TAG" || warn "无任何镜像被回滚"
    # 镜像回滚后需按旧 compose 重建容器
    "$COMPOSE" up -d --no-build --force-recreate backend ai-platform engine frontend 2>/dev/null || true
  else
    warn "无 ROLLBACK_IMAGE_TAG 记录，跳过镜像恢复"
  fi

  if [ -n "$SOURCE_COMMIT" ] && [ "$SOURCE_COMMIT" != "unknown" ] && [ -d "$SOURCE_DIR/.git" ]; then
    if git -C "$SOURCE_DIR" cat-file -e "$SOURCE_COMMIT^{commit}" 2>/dev/null; then
      warn "将源码目录切回升级前版本: $SOURCE_DIR @ ${SOURCE_COMMIT:0:12}"
      git -C "$SOURCE_DIR" stash list >/dev/null 2>&1 && git -C "$SOURCE_DIR" stash push -u -m "pre-rollback auto stash $(date +%F)" >/dev/null 2>&1 || true
      git -C "$SOURCE_DIR" checkout "$SOURCE_COMMIT" >/dev/null 2>&1 \
        && info "源码已切回 ${SOURCE_COMMIT:0:12}（如需回到最新: git -C $SOURCE_DIR checkout main）" \
        || warn "源码切换失败，请手动执行: git -C $SOURCE_DIR checkout $SOURCE_COMMIT"
    else
      warn "源码仓库中不存在提交 $SOURCE_COMMIT（可能是 --depth 1 克隆），跳过源码回滚"
    fi
  else
    info "无源码版本记录或非 git 目录，跳过源码回滚"
  fi
else
  step "3/5 恢复镜像与源码版本（跳过）"
fi

# ---------------- 4. 恢复配置 ----------------
if [ "$MODE" = "all" ] || [ "$MODE" = "config" ]; then
  step "4/5 恢复配置"
  if [ -n "${ENV_BACKUP:-}" ]; then
    cp .env ".env.pre-rollback-$(date +%Y%m%d_%H%M%S)"
    cp "$ENV_BACKUP" .env && info "已恢复 .env <- $ENV_BACKUP（当前 .env 已另存）"
  else
    warn "没有可用的 .env 备份，跳过配置恢复"
  fi
else
  step "4/5 恢复配置（跳过）"
fi

# ---------------- 5. 重新启动并健康检查 ----------------
step "5/5 重新启动服务"
"$COMPOSE" up -d
info "等待服务恢复..."
for i in $(seq 1 120); do
  st="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' aias-backend 2>/dev/null || echo missing)"
  [ "$st" = "healthy" ] && { info "backend 已恢复（healthy）"; break; }
  [ "$i" = "120" ] && die "backend 恢复超时，请排查: $COMPOSE logs backend"
  sleep 5
done
if [ -x ./health-check.sh ]; then
  ./health-check.sh || warn "健康检查存在失败项，请人工确认"
fi
info "回滚完成"
