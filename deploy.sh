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

# 探测源码目录：优先同级 projects，其次旧目录名 sentinel-projects / 内嵌部署
detect_source_dir(){
  if [ -n "$SOURCE_DIR_ARG" ]; then
    echo "$SOURCE_DIR_ARG"; return
  fi
  for cand in ../projects ../sentinel-projects; do
    if [ -d "$cand/sentinel-x" ]; then echo "$cand"; return; fi
  done
  if [ -d ../sentinel-x ]; then echo ".."
  elif [ -d ./projects/sentinel-x ]; then echo "./projects"
  elif [ -d ./sentinel-projects/sentinel-x ]; then echo "./sentinel-projects"
  else echo ""
  fi
}
SOURCE_DIR="$(detect_source_dir)"
set_env_var SOURCE_DIR "${SOURCE_DIR:-../projects}"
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
if grep -qE "^JWT_SECRET=ChangeMe_" .env; then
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
if ! grep -qE "^ADMIN_PASSWORD_HASH=.+" .env; then
  ADMIN_PASS="$(grep -E '^ADMIN_PASSWORD=' .env | head -n1 | cut -d= -f2-)"
  ADMIN_HASH=""
  if command -v python3 >/dev/null 2>&1 && python3 -c "import bcrypt" >/dev/null 2>&1; then
    ADMIN_HASH=$(python3 -c "import bcrypt,sys; print(bcrypt.hashpw(sys.argv[1].encode(), bcrypt.gensalt(10)).decode())" "$ADMIN_PASS")
  elif command -v docker >/dev/null 2>&1; then
    ADMIN_HASH=$(printf '%s' "$ADMIN_PASS" | docker run --rm -i python:3.11-slim sh -c \
      "pip install --quiet bcrypt && python -c \"import bcrypt,sys; print(bcrypt.hashpw(sys.stdin.read().encode(), bcrypt.gensalt(10)).decode())\"" 2>/dev/null | tail -n1)
  fi
  # 单引号包裹：BCrypt 哈希含 $，防止 shell source 与 compose 插值破坏其字面值
  if [ -n "$ADMIN_HASH" ]; then
    set_env_var ADMIN_PASSWORD_HASH "'$ADMIN_HASH'"
    info "管理员初始密码已随机生成（写入 .env 的 ADMIN_PASSWORD，仅首次登录使用）"
  else
    warn "BCrypt 哈希生成失败，将使用占位密码模式：MySQL 写入占位值，backend 启动时自动重哈希（不存在固定弱密码）"
  fi
  unset ADMIN_PASS ADMIN_HASH
fi

# =============================================================
# 4. 拉取源码
# =============================================================
step "4/9 拉取源码"

SOURCE_DIR="$(grep -E '^SOURCE_DIR=' .env | head -n1 | cut -d= -f2-)"
SOURCE_REPO_URL="${SOURCE_REPO_URL:-https://gitee.com/aptes-906/sentinel.git}"

is_source_tree(){ [ -f "$1/sentinel-x/pom.xml" ] && [ -d "$1/engine" ]; }

if ! is_source_tree "$SOURCE_DIR"; then
  info "源码目录无效（$SOURCE_DIR），尝试克隆源码仓库..."
  if [ -e ../projects ] && ! is_source_tree ../projects; then
    die "../projects 已存在但不是有效的源码仓库，请清理或手动指定: ./deploy.sh <源码路径>"
  fi
  git clone --depth 1 "$SOURCE_REPO_URL" ../projects || die "源码克隆失败，请手动执行: git clone $SOURCE_REPO_URL ../projects"
  set_env_var SOURCE_DIR "../projects"
  SOURCE_DIR="../projects"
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
  if docker image inspect "sentinel-x/$svc:4.0" >/dev/null 2>&1; then
    docker tag "sentinel-x/$svc:4.0" "sentinel-x/$svc:$ROLLBACK_TAG" && REBUILT=1
  fi
done
if [ "$REBUILT" -eq 1 ]; then
  info "已备份当前镜像标签: sentinel-x/*:$ROLLBACK_TAG（回滚时使用）"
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

if docker ps -a --format '{{.Names}}' | grep -q '^sentinel-mysql$'; then
  if [ "$(docker inspect -f '{{.State.Running}}' sentinel-mysql 2>/dev/null || echo false)" = "true" ]; then
    DB_DUMP="backups/db/pre_upgrade_$TS.sql.gz"
    info "检测到运行中的数据库，升级前备份 -> $DB_DUMP"
    docker exec sentinel-mysql sh -c 'exec mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --single-transaction --routines --triggers --databases "$MYSQL_DATABASE"' 2>/dev/null | gzip > "$DB_DUMP" \
      || warn "数据库备份失败（若为全新数据卷可忽略）"
    [ -s "$DB_DUMP" ] || warn "备份文件为空，请人工确认数据库状态后再继续"
  else
    warn "数据库容器存在但未运行；数据卷中已有初始化数据，init.sql 不会重复执行（仅首次启动生效）"
  fi
else
  info "全新部署：init.sql 与 90-admin-user.sh 将在 MySQL 首次启动时自动执行（建库建表 + 创建 admin 账号）"
fi

info "优先启动 MySQL 并等待就绪..."
"$COMPOSE" up -d mysql
for i in $(seq 1 60); do
  st="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' sentinel-mysql 2>/dev/null || echo missing)"
  [ "$st" = "healthy" ] && { info "MySQL 已就绪"; break; }
  [ "$i" = "60" ] && die "MySQL 启动超时，请排查: $COMPOSE logs mysql"
  sleep 5
done

# =============================================================
# 7. 启动服务
# =============================================================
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

wait_service sentinel-mysql    health
wait_service sentinel-redis    health
wait_service sentinel-rabbitmq health
wait_service sentinel-backend  health
wait_service sentinel-ai       running
wait_service sentinel-engine   running
wait_service sentinel-frontend running

if [ -x ./health-check.sh ]; then
  ./health-check.sh || warn "健康检查存在失败项，请根据上方输出排查"
fi

# =============================================================
# 9. 输出访问地址
# =============================================================
step "9/9 部署结果"

LOCAL_IP="$(hostname -I 2>/dev/null | awk '{print $1}' || ip -4 addr show scope global 2>/dev/null | awk '/inet /{print $2; exit}' | cut -d/ -f1 || true)"
ADMIN_INIT_PASS="$(grep -E '^ADMIN_PASSWORD=' .env | head -n1 | cut -d= -f2-)"
cat <<EOF

============================================================
  Sentinel-X V4.0 部署完成
============================================================
  访问地址      : https://localhost  （自签名证书，浏览器会提示风险，点击继续即可）
EOF
if [ -n "${LOCAL_IP:-}" ]; then
  echo "  局域网访问    : https://${LOCAL_IP}"
fi
cat <<EOF
  管理员账号    : admin
  初始密码      : ${ADMIN_INIT_PASS:-未找到（请检查 .env 的 ADMIN_PASSWORD）}
                  （仅首次登录使用，系统会强制要求修改密码，请登录后立即更改）
  后端指标接口  : http://127.0.0.1:8080/actuator/prometheus （供 Prometheus 抓取）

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
============================================================
EOF
