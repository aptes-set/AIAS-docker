#!/usr/bin/env bash
# P2-07 模式 B 启动脚本：Xvfb -> x11vnc -> noVNC(websockify) -> auth-browser-helper
#
# 实测教训（容器重启后 noVNC 一片空白）：
#   容器重启会保留文件系统，/tmp/.X99-lock 和 /tmp/.X11-unix/X99 还在，
#   Xvfb 看到 lock 就认为"已有 X server"，直接退出；
#   x11vnc 随即 XOpenDisplay failed 变成 defunct，websockify 空转 —— 画面永远出不来。
#   所以启动前必须清残留、启动后必须等 socket 真正就绪，而不是 sleep 1 了事。
set -euo pipefail

: "${DISPLAY:=:99}"
: "${VNC_RESOLUTION:=1440x900x24}"
: "${AUTH_HELPER_PORT:=18800}"
: "${VNC_PORT:=5900}"
: "${NOVNC_PORT:=6080}"

NUM="${DISPLAY#:}"
LOCK="/tmp/.X${NUM}-lock"
SOCK="/tmp/.X11-unix/X${NUM}"

rm -f "$LOCK" "$SOCK" 2>/dev/null || true
mkdir -p /tmp/.X11-unix

echo "[browser-handoff] display=${DISPLAY} resolution=${VNC_RESOLUTION}"

# 1) 虚拟屏（-ac 关掉 X 访问控制，x11vnc 才连得上）；等 socket 就绪，最多 20s
start_xvfb() {
  Xvfb "${DISPLAY}" -screen 0 "${VNC_RESOLUTION}" -nolisten tcp -ac &
  XVFB_PID=$!
}
start_xvfb
for _ in $(seq 1 100); do
  [ -S "$SOCK" ] && break
  if ! kill -0 "$XVFB_PID" 2>/dev/null; then
    echo "[browser-handoff] Xvfb exited early; cleaning and retrying" >&2
    rm -f "$LOCK" "$SOCK" 2>/dev/null || true
    sleep 0.5
    start_xvfb
  fi
  sleep 0.2
done
if [ -S "$SOCK" ]; then
  echo "[browser-handoff] X socket ready: $SOCK"
else
  echo "[browser-handoff] WARN X socket not ready after 20s" >&2
fi

# 2) VNC：只监听容器内端口，由 websockify 转发；失败重试 3 次
VNC_PID=""
for attempt in 1 2 3; do
  x11vnc -display "${DISPLAY}" -rfbport "${VNC_PORT}" -forever -shared -nopw -quiet \
         -noxdamage -repeat -nowf >/tmp/x11vnc.log 2>&1 &
  VNC_PID=$!
  sleep 1.5
  if kill -0 "$VNC_PID" 2>/dev/null; then
    echo "[browser-handoff] x11vnc up (pid=$VNC_PID, port=$VNC_PORT)"
    break
  fi
  echo "[browser-handoff] x11vnc attempt ${attempt} failed:" >&2
  tail -5 /tmp/x11vnc.log >&2 || true
  sleep 1
done

# 3) noVNC 网页
websockify --web=/usr/share/novnc/ "${NOVNC_PORT}" "127.0.0.1:${VNC_PORT}" \
  >/tmp/websockify.log 2>&1 &
sleep 1
if ss -ltn 2>/dev/null | grep -q ":${NOVNC_PORT}"; then
  echo "[browser-handoff] noVNC up on :${NOVNC_PORT}"
else
  echo "[browser-handoff] WARN noVNC not listening; see /tmp/websockify.log" >&2
  tail -5 /tmp/websockify.log >&2 || true
fi

# 4) helper 自身（任务绑定 + 刷脸检测）；前台运行，容器生命周期跟着它
exec python3 /opt/browser-handoff/auth_browser_helper.py
