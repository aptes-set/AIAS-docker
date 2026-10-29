#!/usr/bin/env bash
# 重置 admin 密码（离线可用）。用法:
#   ./reset-admin-password.sh                  # 随机
#   ./reset-admin-password.sh 'MyPass123'      # 指定
#   NO_RESTART=1 ./reset-admin-password.sh     # 只改库
set -euo pipefail
cd "$(dirname "$0")"

[ -f .env ] || { echo ".env 不存在"; exit 1; }
PASS="${1:-}"
if [ -z "$PASS" ]; then
  PASS="$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 18)"
fi

set_env() {
  local k="$1" v="$2"
  if grep -qE "^${k}=" .env; then
    awk -v k="$k" -v v="$v" 'BEGIN{FS=OFS="="} $1==k{$0=k"="v} {print}' .env > .env.tmp && mv .env.tmp .env
  else
    printf '%s=%s\n' "$k" "$v" >> .env
  fi
}
set_env ADMIN_PASSWORD "$PASS"
set_env ADMIN_PASSWORD_HASH ""

MP="$(grep -E '^MYSQL_ROOT_PASSWORD=' .env | head -n1 | cut -d= -f2-)"
DB="$(grep -E '^MYSQL_DATABASE=' .env | head -n1 | cut -d= -f2-)"
[ -n "$DB" ] || DB=sentinel_x

MARKER='$sentinel-plain$'
SQL="SET NAMES utf8mb4; UPDATE \`${DB}\`.user_account SET password='${MARKER}${PASS}', must_change_password=1 WHERE username='admin';"
printf '%s\n' "$SQL" > /tmp/reset_admin.sql
docker cp /tmp/reset_admin.sql sentinel-mysql:/tmp/reset_admin.sql >/dev/null
docker exec -e MYSQL_PWD="$MP" sentinel-mysql sh -c 'mysql --default-character-set=utf8mb4 -uroot -N < /tmp/reset_admin.sql'
docker exec sentinel-mysql rm -f /tmp/reset_admin.sql >/dev/null
rm -f /tmp/reset_admin.sql

echo "[OK] admin 密码已重置: $PASS （首次登录强制改密）"
if [ "${NO_RESTART:-0}" != "1" ]; then
  echo "[..] 重建 backend ..."
  docker compose -f docker-compose.yml up -d --no-deps --force-recreate backend
  for i in $(seq 1 60); do
    st="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' sentinel-backend 2>/dev/null || true)"
    [ "$st" = "healthy" ] && { echo "[OK] backend healthy"; break; }
    sleep 3
  done
fi
