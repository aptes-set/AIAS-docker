#!/usr/bin/env bash
# show-admin-password.sh -- 显示当前部署的管理员账号与初始密码（从 .env 读取）。
set -u
cd "$(dirname "$0")" || exit 1

if [ ! -f .env ]; then
  echo "[错误] 当前目录没有 .env，说明还没部署过。先运行：./deploy.sh" >&2
  exit 1
fi

PWD_VAL="$(grep -E '^ADMIN_PASSWORD=' .env | head -n1 | cut -d= -f2- || true)"
HASH_VAL="$(grep -E '^ADMIN_PASSWORD_HASH=' .env | head -n1 | cut -d= -f2- || true)"

echo
echo "  AIAS 管理员账号"
echo "  账号 : admin"
if [ -n "${PWD_VAL}" ]; then
  echo "  密码 : ${PWD_VAL}"
elif [ -n "${HASH_VAL}" ]; then
  echo "  密码 : 使用 ADMIN_PASSWORD_HASH（BCrypt 摘要），明文不在此处"
  echo "         忘记了就重置：./reset-admin-password.sh"
else
  echo "  密码 : .env 里没有 ADMIN_PASSWORD"
  echo "         （可能只跑了 docker compose up，密码在 backend 启动日志里）"
  echo "         查看：docker logs aias-backend 2>&1 | grep '初始密码'"
  echo "         或重置：./reset-admin-password.sh"
fi

for f in "${HOME}/Desktop/AIAS-管理员凭据.txt" "${HOME}/AIAS-管理员凭据.txt"; do
  [ -f "$f" ] && echo && echo "  凭据文件 : $f"
done

echo
echo "  注意：升级部署时后端不会覆盖数据库里已有的密码，"
echo "        上面显示的值可能已失效；请优先用 reset-admin-password 重设。"
echo
