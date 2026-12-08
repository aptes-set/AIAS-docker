#!/usr/bin/env bash
# P2-07 模式 B 启动脚本：Xvfb -> x11vnc -> noVNC(websockify) -> auth-browser-helper
set -euo pipefail

: "${DISPLAY:=:99}"
: "${VNC_RESOLUTION:=1440x900x24}"
: "${AUTH_HELPER_PORT:=18800}"
: "${VNC_PORT:=5900}"
: "${NOVNC_PORT:=6080}"

echo "[browser-handoff] display=${DISPLAY} resolution=${VNC_RESOLUTION}"

# 1) 虚拟屏（无物理显示器也能跑有头浏览器）
Xvfb "${DISPLAY}" -screen 0 "${VNC_RESOLUTION}" -nolisten tcp &
sleep 1

# 2) VNC 服务：只监听容器内的 5900，由 websockify 转发
x11vnc -display "${DISPLAY}" -rfbport "${VNC_PORT}" -forever -shared -nopw -quiet &

# 3) noVNC：浏览器打开 http://HOST:6080/vnc.html?autoconnect=1&resize=scale
websockify --web=/usr/share/novnc/ "${NOVNC_PORT}" "127.0.0.1:${VNC_PORT}" &

# 4) helper 自身（任务绑定 + 刷脸检测）；前台运行，容器生命周期跟着它
exec python3 /opt/browser-handoff/auth_browser_helper.py
