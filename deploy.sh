#!/usr/bin/env bash
# =============================================================
# Sentinel-X V4.0 一键部署脚本（Ubuntu / Debian / CentOS / Rocky）
#
# 流程：环境检测 -> Docker 检测 -> 创建环境变量 -> 拉取源码
#       -> 构建镜像 -> 初始化数据库 -> 启动服务 -> 健康检查 -> 输出访问地址
# 用法：./deploy.sh [SOURCE_DIR]
#   SOURCE_DIR 可选：源码仓库路径，默认自动探测 ../projects
# =============================================================
set -euo pipefail

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

RED='\033[31m'; GREEN='\033[32m'; YELLOW='\033[33m'; CYAN='\033[36m'; NC='\033[0m'
info(){ echo -e "${GREEN}[deploy]${NC} $*"; }
warn(){ echo -e "${YELLOW}[deploy]${NC} $*"; }
die(){ echo -e "${RED}[deploy][错误]${NC} $*" >&2; exit 1; }
step(){ echo -e "\n${CYAN}========== $* ==========${NC}"; }

SOURCE_DIR_ARG="${1:-}"
TS="$(date +%Y%m%d_%H%M%S)"
mkdir -p backups/db backups/images

# =============================================================
# 1. 环境检测
# =============================================================
step "1/9 环境检测"

OS_ID="unknown"; OS_FAMILY=""
if [ -r /etc/os-release ]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  OS_ID="${ID:-unknown}"
  OS_FAMILY="${ID_LIKE:-}"
fi
info "操作系统: ${PRETTY_NAME:-$OS_ID}"
case "$OS_ID" in
  ubuntu|debian|centos|rocky|almalinux|rhel|fedora|ol|amzn)
    info "受支持的发行版: $OS_ID" ;;
  *)
    if echo "$OS_FAMILY" | grep -qiE 'debian|rhel|fedora'; then
      warn "发行版 $OS_ID 属于已知家族（$OS_FAMILY），继续执行"
    else
      warn "未识别的发行版 $OS_ID，脚本将继续，但 Docker 安装引导可能不可用"
    fi ;;
esac

for cmd in git curl openssl; do
  command -v "$cmd" >/dev/null 2>&1 || die "缺少依赖命令: $cmd（Ubuntu/Debian: sudo apt-get install -y git curl openssl；CentOS: sudo dnf install -y git curl openssl）"
done
info "git / curl / openssl 检查通过"

DISK_FREE_KB="$(df -Pk . | awk 'NR==2 {print $4}')"
if [ "${DISK_FREE_KB:-0}" -lt $((20 * 1024 * 1024)) ]; then
  die "磁盘剩余空间不足 20GB（当前 $((DISK_FREE_KB / 1024 / 1024)) GB），首次构建镜像需要较大空间"
fi
info "磁盘剩余空间: $((DISK_FREE_KB / 1024 / 1024)) GB"
if [ -r /proc/meminfo ]; then
  MEM_MB="$(awk '/^MemTotal/ {print int($2/1024)}' /proc/meminfo)"
  info "内存: ${MEM_MB} MB（建议 ≥ 4096 MB）"
  [ "${MEM_MB:-0}" -lt 2048 ] && warn "内存偏低，全栈启动可能缓慢或 OOM"
fi

# =============================================================
# 2. Docker 检测
# =============================================================
step "2/9 Docker 检测"

install_docker(){
  info "下载 Docker 官方安装脚本（get.docker.com）后执行..."
  local installer
  installer="$(mktemp /tmp/getdocker.XXXXXXXX.sh)"
  if curl -fsSL --proto '=https' --tlsv1.2 https://get.docker.com -o "$installer"; then
    sh "$installer"
    rm -f "$installer"
    if command -v systemctl >/dev/null 2>&1; then
      sudo systemctl enable --now docker 2>/dev/null || sudo service docker start || true
    else
      sudo service docker start || true
    fi
  else
    rm -f "$installer"
    die "Docker 安装脚本下载失败，请手动安装：
       Ubuntu/Debian: sudo apt-get update && sudo apt-get install -y docker.io docker-compose-plugin
       CentOS/Rocky : sudo dnf -y install dnf-plugins-core && sudo dnf config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo && sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
       通用         : 下载 https://get.docker.com 后以 sh 执行"
  fi
}

if ! command -v docker >/dev/null 2>&1; then
  warn "未检测到 Docker"
  if [ -t 0 ]; then
    read -r -p "是否自动安装 Docker？[y/N] " ans
    case "$ans" in [yY]|[yY][eE][sS]) install_docker ;; *) die "已取消。请手动安装 Docker 后重新执行本脚本。" ;; esac
  else
    install_docker
  fi
fi
docker info >/dev/null 2>&1 || die "Docker 已安装但守护进程未运行，请执行: sudo systemctl start docker（或将当前用户加入 docker 组后重新登录）"

if docker compose version >/dev/null 2>&1; then
  COMPOSE=(docker compose)
elif command -v docker-compose >/dev/null 2>&1; then
  COMPOSE=(docker-compose)
  warn "检测到旧版 docker-compose，建议升级到 Docker Compose v2"
else
  die "未检测到 Docker Compose，请安装 Compose v2：https://docs.docker.com/compose/install/"
fi
info "Docker 环境检查通过（$("$COMPOSE" version --short 2>/dev/null || echo compose-ok)）"

# =============================================================
# 3. 创建环境变量
# =============================================================
step "3/9 创建环境变量"

rand_b64(){
  local n="$1"
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -base64 "$n" | tr -d '\n'
  else
    head -c "$n" /dev/urandom | base64 | tr -d '\n'
  fi
}

set_env_var(){
  local key="$1" value="$2"
  if grep -qE "^${key}=" .env; then
    sed -i.bak "s|^${key}=.*|${key}=${value}|" .env && rm -f .env.bak
  else
    printf '%s=%s\n' "$key" "$value" >> .env
  fi
}

if [ ! -f .env ]; then
  cp env/.env.example .env
  info "已从 env/.env.example 生成 .env"
else
  info "检测到已有 .env，保留现有人工配置"
  cp .env ".env.bak-$TS"
  info "原 .env 已备份为 .env.bak-$TS"
fi

# B9：旧命名（库名 sentinel_x / 应用用户 sentinel）迁移到 aias
LEGACY_DB="$(grep -E '^MYSQL_DATABASE=sentinel_x' .env >/dev/null 2>&1 && echo 1 || true)"
LEGACY_USER="$(grep -E '^MYSQL_USER=sentinel$' .env >/dev/null 2>&1 && echo 1 || true)"
if [ -n "$LEGACY_DB$LEGACY_USER" ]; then
  warn "检测到旧命名：MYSQL_DATABASE=sentinel_x / MYSQL_USER=sentinel（8.0 起统一为 aias）"
  if docker volume ls --format '{{.Name}}' | grep -q mysql_data; then
    die "已存在 MySQL 数据卷，直接改库名会让 backend 连到空库。
     处理方式（任选其一）：
       1) 确认不需要老数据：docker compose down -v 后重跑本脚本
       2) 保留数据：先 mysqldump sentinel_x 导出，改 .env 后导入到 aias（详见 docs/DEPLOYMENT.md）"
  fi
  sed -i.bak 's/^MYSQL_DATABASE=sentinel_x$/MYSQL_DATABASE=aias/; s/^MYSQL_USER=sentinel$/MYSQL_USER=aias/' .env
  info "已把 .env 的库名/用户改为 aias"
fi

# 探测源码目录：优先相邻 AIAS，其次 projects/AIAS
detect_source_dir(){
  if [ -n "$SOURCE_DIR_ARG" ]; then
    echo "$SOURCE_DIR_ARG"; return
  fi
  for cand in ../AIAS ../projects/AIAS ./AIAS; do
    if [ -d "$cand/backend" ]; then echo "$cand"; return; fi
  done
  echo "../AIAS"
}
SOURCE_DIR="$(detect_source_dir)"
set_env_var SOURCE_DIR "${SOURCE_DIR:-../AIAS}"
if [ -n "$SOURCE_DIR" ]; then
  info "源码目录: $SOURCE_DIR"
else
  warn "未找到源码目录，将在第 4 步自动克隆到 ../projects"
fi

# 仅替换仍为 ChangeMe_ 占位符的敏感项，已有人工配置的值不会被覆盖
FILLED=0
for key in MYSQL_ROOT_PASSWORD MYSQL_PASSWORD REDIS_PASSWORD RABBITMQ_DEFAULT_PASS; do
  if grep -qE "^${key}=ChangeMe_" .env; then
    set_env_var "$key" "$(rand_b64 32)"; FILLED=1
  fi
done
if grep -qE "^JWT_SECRET=($|ChangeMe_)" .env; then
  set_env_var JWT_SECRET "$(rand_b64 64)"; FILLED=1   # JWT 要求至少 32 字节
fi
[ "$FILLED" -eq 1 ] && info "已为 .env 填充强随机密码 / JWT Secret（请妥善保管，勿提交 Git）" \
                    || info ".env 无 ChangeMe_ 占位符残留，保留现有配置"

# 初始管理员密码：ADMIN_PASSWORD 随机生成并始终写入 .env（明文，供后端兜底重哈希）；
# ADMIN_PASSWORD_HASH 尽力而为生成（本机 python3+bcrypt -> 官方 python 镜像），
# 由 MySQL 初始化脚本按“哈希优先、占位密码兜底”创建 admin 账号
if ! grep -qE "^ADMIN_PASSWORD=.+" .env; then
  info "正在生成随机管理员初始密码..."
  set_env_var ADMIN_PASSWORD "$(rand_b64 18)"
fi
# 管理员密码统一走占位模式（离线可用，不依赖 pip/bcrypt）
if ! grep -qE "^ADMIN_PASSWORD_HASH=.+" .env; then
  info "管理员密码使用占位模式：MySQL 写入占位值，backend 启动时用 ADMIN_PASSWORD 重哈希"
fi

# =============================================================
# 4. 拉取源码
# =============================================================
step "4/9 拉取源码"

SOURCE_DIR="$(grep -E '^SOURCE_DIR=' .env | head -n1 | cut -d= -f2-)"
SOURCE_REPO_URL="${SOURCE_REPO_URL:-https://gitee.com/aptes-906/AIAS.git}"

is_source_tree(){ [ -f "$1/backend/pom.xml" ] && [ -d "$1/engine" ]; }

if ! is_source_tree "$SOURCE_DIR"; then
  info "源码目录无效（$SOURCE_DIR），尝试克隆源码仓库..."
  if [ -e ../AIAS ] && ! is_source_tree ../AIAS; then
    die "../AIAS 已存在但不是有效的源码仓库，请清理或手动指定: ./deploy.sh <源码路径>"
  fi
  git clone --depth 1 "$SOURCE_REPO_URL" ../AIAS || die "源码克隆失败，请手动执行: git clone $SOURCE_REPO_URL ../AIAS"
  set_env_var SOURCE_DIR "../AIAS"
  SOURCE_DIR="../AIAS"
else
  if git -C "$SOURCE_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    info "更新源码（git pull --ff-only）..."
    git -C "$SOURCE_DIR" pull --ff-only 2>/dev/null || warn "源码更新失败（本地有改动或网络问题），使用现有代码继续"
  fi
fi
SOURCE_COMMIT="$(git -C "$SOURCE_DIR" rev-parse HEAD 2>/dev/null || echo unknown)"
info "源码就绪: $SOURCE_DIR @ ${SOURCE_COMMIT:0:12}"

# =============================================================
# 5. 构建镜像
# =============================================================
step "5/9 构建镜像"

ROLLBACK_TAG="rollback-$TS"
REBUILT=0
for svc in backend engine ai-platform frontend; do
  if docker image inspect "aias/$svc:8.0" >/dev/null 2>&1; then
    docker tag "aias/$svc:8.0" "aias/$svc:$ROLLBACK_TAG" && REBUILT=1
  fi
done
if [ "$REBUILT" -eq 1 ]; then
  info "已备份当前镜像标签: aias/*:$ROLLBACK_TAG（回滚时使用）"
  printf 'ROLLBACK_IMAGE_TAG=%s\nDEPLOY_TIME=%s\nSOURCE_COMMIT=%s\nSOURCE_DIR=%s\n' \
    "$ROLLBACK_TAG" "$TS" "$SOURCE_COMMIT" "$SOURCE_DIR" > backups/last-deploy.env
else
  info "首次部署，无旧镜像需要备份"
  printf 'ROLLBACK_IMAGE_TAG=\nDEPLOY_TIME=%s\nSOURCE_COMMIT=%s\nSOURCE_DIR=%s\n' \
    "$TS" "$SOURCE_COMMIT" "$SOURCE_DIR" > backups/last-deploy.env
fi

info "开始构建镜像（首次构建需下载依赖，可能耗时 5-15 分钟）..."
"$COMPOSE" build

# =============================================================
# 6. 初始化数据库
# =============================================================
step "6/9 初始化数据库"

set -a; . ./.env; set +a

if docker ps -a --format '{{.Names}}' | grep -q '^aias-mysql$'; then
  if [ "$(docker inspect -f '{{.State.Running}}' aias-mysql 2>/dev/null || echo false)" = "true" ]; then
    DB_DUMP="backups/db/pre_upgrade_$TS.sql.gz"
    info "检测到运行中的数据库，升级前备份 -> $DB_DUMP"
    docker exec aias-mysql sh -c 'exec mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --single-transaction --routines --triggers --databases "$MYSQL_DATABASE"' 2>/dev/null | gzip > "$DB_DUMP" \
      || warn "数据库备份失败（若为全新数据卷可忽略）"
    [ -s "$DB_DUMP" ] || warn "备份文件为空，请人工确认数据库状态后再继续"
  else
    warn "数据库容器存在但未运行：数据卷里已有旧数据；库结构仍由 backend Flyway 在启动时校验/补齐"
  fi
else
  info "全新部署：库结构由 backend Flyway 在启动时全量创建（V1..V23），admin 由 AdminAccountInitializer 自举"
fi

info "优先启动 MySQL 并等待就绪..."
"$COMPOSE" up -d mysql
for i in $(seq 1 60); do
  st="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' aias-mysql 2>/dev/null || echo missing)"
  [ "$st" = "healthy" ] && { info "MySQL 已就绪"; break; }
  [ "$i" = "60" ] && die "MySQL 启动超时，请排查: $COMPOSE logs mysql"
  sleep 5
done

# =============================================================
# 7. 启动服务
# =============================================================
# 7/9 启动服务
step "7/9 启动服务"

mkdir -p certs
if [ ! -f certs/fullchain.pem ] || [ ! -f certs/privkey.pem ]; then
  info "未检测到 TLS 证书，生成自签名证书（仅测试用，生产请替换为 CA 签发证书）..."
  openssl req -x509 -nodes -newkey rsa:2048 -days 365 \
    -keyout certs/privkey.pem -out certs/fullchain.pem \
    -subj "/CN=sentinel-x.local" \
    -addext "subjectAltName=DNS:localhost,DNS:sentinel-x.local,IP:127.0.0.1" >/dev/null 2>&1 \
    && info "自签名证书已生成至 certs/" \
    || warn "自签名证书生成失败；frontend 容器启动时会自动生成"
fi

info "启动全部服务..."
"$COMPOSE" up -d

# =============================================================
# 8. 健康检查
# =============================================================
step "8/9 健康检查"

wait_service(){
  local name="$1" mode="${2:-health}" i status
  info "等待 $name 就绪 ..."
  for i in $(seq 1 120); do
    if [ "$mode" = "health" ]; then
      status=$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$name" 2>/dev/null || echo "missing")
    else
      status=$(docker inspect -f '{{.State.Status}}' "$name" 2>/dev/null || echo "missing")
    fi
    case "$status" in
      healthy) info "$name 已就绪（healthy）"; return 0 ;;
      running) info "$name 已就绪（running）"; return 0 ;;
      missing) : ;;
      *) printf '\r    %-16s 当前状态: %s' "$name" "$status" ;;
    esac
    sleep 5
  done
  die "$name 超时未就绪，请排查: $COMPOSE logs $name"
}

wait_service aias-mysql    health
wait_service aias-redis    health
wait_service aias-rabbitmq health
wait_service aias-backend  health
wait_service aias-ai       running
wait_service aias-engine   running
wait_service aias-engine-tools health
wait_service aias-frontend running

if [ -x ./health-check.sh ]; then
  ./health-check.sh || warn "健康检查存在失败项，请根据上方输出排查"
fi

# -------------------------------------------------------------
# 8.5 应用账号（aias）幂等补建 + 部署前 admin 探测
# -------------------------------------------------------------
step "8.5/9 应用账号（aias）自检"

MYSQL_ROOT_PW="$(grep -E '^MYSQL_ROOT_PASSWORD=' .env | head -n1 | cut -d= -f2- || true)"
DB_NAME="$(grep -E '^MYSQL_DATABASE=' .env | head -n1 | cut -d= -f2- || true)"
[ -n "$DB_NAME" ] || DB_NAME="aias"

if command -v pwsh >/dev/null 2>&1 && [ -f "${SOURCE_DIR}/scripts/migrate/ensure_app_user.ps1" ]; then
  pwsh -NoProfile -File "${SOURCE_DIR}/scripts/migrate/ensure_app_user.ps1" \
    -Host 127.0.0.1 -Port 3307 -User root -Password "$MYSQL_ROOT_PW" \
    || die "ensure_app_user 失败：aias 用户未就绪，backend 会报 1045"
  info "应用账号就绪"
else
  warn "未安装 pwsh 或缺少 ensure_app_user.ps1，跳过应用账号补建"
  warn "老数据卷上首次启动前请手工执行该脚本，否则 backend 报 1045"
fi

ADMIN_EXISTED=0
if [ -n "$MYSQL_ROOT_PW" ]; then
  CNT="$(docker exec -e MYSQL_PWD="$MYSQL_ROOT_PW" aias-mysql \
        mysql -uroot -N -B -e "SELECT COUNT(*) FROM \`${DB_NAME}\`.user_account WHERE username='admin';" 2>/dev/null || true)"
  if [ "$(echo "${CNT:-0}" | tr -d '[:space:]')" = "1" ]; then
    ADMIN_EXISTED=1
    warn "检测到数据库里已有 admin：本次不会覆盖其密码（升级 / 复用数据卷）"
  else
    info "数据库里还没有 admin：本次由 backend 自举创建"
  fi
fi

# =============================================================
# 9. 输出访问地址
# =============================================================
step "9/9 部署结果"

LOCAL_IP="$(hostname -I 2>/dev/null | awk '{print $1}' || ip -4 addr show scope global 2>/dev/null | awk '/inet /{print $2; exit}' | cut -d/ -f1 || true)"
ADMIN_INIT_PASS="$(grep -E '^ADMIN_PASSWORD=' .env | head -n1 | cut -d= -f2- || true)"

# 凭据文件写到桌面（终端滚走了也能找回）
CRED_DIR="${HOME}/Desktop"
[ -d "$CRED_DIR" ] || CRED_DIR="${HOME}"
CRED_FILE="${CRED_DIR}/AIAS-管理员凭据.txt"
if [ "$ADMIN_EXISTED" = "1" ]; then
  CRED_PASS="（沿用数据库里已有的密码，本次未修改；忘记请运行 ./reset-admin-password.sh）"
  CRED_NOTE="本次为升级/复用数据卷部署，管理员密码以数据库为准。"
else
  CRED_PASS="${ADMIN_INIT_PASS:-（未在 .env 中找到，请看 backend 启动日志）}"
  CRED_NOTE="首次部署生成的管理员密码，首次登录会强制修改。"
fi
if cat > "$CRED_FILE" <<EOF
AIAS 8.0 部署凭据
生成时间 : $(date '+%Y-%m-%d %H:%M:%S')
访问地址 : http://127.0.0.1/          （本机）
           http://${LOCAL_IP:-<内网IP>}/     （同内网其它机器）
           https://127.0.0.1/         （自签名证书，浏览器提示风险点"继续"）
管理员   : admin
密码     : ${CRED_PASS}

${CRED_NOTE}

首次登录会强制修改密码。多人使用时：admin 登录后到「设置 → 访问」新建用户并分配角色。
忘记密码：cd $(pwd); ./reset-admin-password.sh
本文件包含明文密码，看完请删除或妥善保存，不要提交到 Git。
EOF
then
  chmod 600 "$CRED_FILE" 2>/dev/null || true
  CRED_SAVED="$CRED_FILE"
else
  CRED_SAVED="写入失败（权限不足），请看上方输出或 .env"
fi

cat <<EOF

============================================================
  AIAS 8.0 部署完成
============================================================
  访问地址      : http://127.0.0.1/          （本机）
                  http://${LOCAL_IP:-<内网IP>}/     （同内网其它机器）
                  https://127.0.0.1/         （自签名证书，点"继续"即可）
EOF
if [ "$ADMIN_EXISTED" = "1" ]; then
  cat <<EOF
  管理员账号    : admin
  密码          : 沿用数据库中已有的密码（本次部署没有修改它）
                  .env 里的值可能已失效，不要直接照抄
  忘记密码      : cd $(pwd); ./reset-admin-password.sh
EOF
else
  cat <<EOF
  管理员账号    : admin
  初始密码      : ${ADMIN_INIT_PASS:-未找到（请检查 .env）}
                  （首次登录会强制修改密码，请登录后立即更改）
EOF
fi
cat <<EOF
  凭据已保存    : ${CRED_SAVED}
  后端指标接口  : http://127.0.0.1:18082/actuator/prometheus

  常用命令：
    健康检查  : ./health-check.sh
    回滚      : ./rollback.sh
    监控      : $COMPOSE -f docker-compose.yml -f docker-compose.monitoring.yml up -d prometheus grafana
    日志      : $COMPOSE logs -f backend

  提示：
  - .env 内含自动生成的数据库/Redis/MQ 密码与 JWT Secret，请勿提交 Git
  - 生产环境请将 certs/ 下的自签名证书替换为 CA 签发证书后重启 frontend：
      $COMPOSE restart frontend
  - 本次部署快照: backups/last-deploy.env（镜像回滚标签 $ROLLBACK_TAG）
  - 想看密码：./show-admin-password.sh
============================================================
EOF
