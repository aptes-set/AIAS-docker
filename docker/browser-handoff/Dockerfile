# P2-07 模式 B：服务器 noVNC 浏览器交接镜像
#
# 基础镜像自带 Playwright + Chromium，这里只补 Xvfb / x11vnc / noVNC。
# 容器里有头浏览器画面通过 noVNC(6080) 暴露给操作者，操作者在网页里自己输入账号密码；
# 密码只在容器内浏览器里流转，不经过 AI 后端。
ARG PLAYWRIGHT_IMAGE=mcr.microsoft.com/playwright/python:v1.49.0-jammy
FROM ${PLAYWRIGHT_IMAGE}

ENV DEBIAN_FRONTEND=noninteractive \
    DISPLAY=:99 \
    VNC_RESOLUTION=1440x900x24 \
    AUTH_HELPER_HOST=0.0.0.0 \
    AUTH_HELPER_PORT=18800 \
    AUTH_HELPER_CHANNEL= \
    AUTH_HELPER_HEADLESS=0 \
    AUTH_HELPER_LAUNCH_ARGS=--no-sandbox,--disable-dev-shm-usage \
    AUTH_HELPER_CONCURRENCY=serial

# 中文字体：登录页中文 label 才能在 noVNC 里正常显示
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        xvfb x11vnc novnc websockify fonts-noto-cjk \
    && rm -rf /var/lib/apt/lists/*

# 该基础镜像只预置了 /ms-playwright 下的浏览器二进制，没有 Python 包；
# helper 是 Python 程序，必须显式安装与浏览器版本匹配的 playwright（1.49.0 -> chromium-1148）。
RUN pip install --no-cache-dir playwright==1.49.0
ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright

WORKDIR /opt/browser-handoff
COPY entrypoint.sh /opt/browser-handoff/entrypoint.sh
COPY auth_browser_helper.py /opt/browser-handoff/auth_browser_helper.py
RUN chmod +x /opt/browser-handoff/entrypoint.sh

EXPOSE 6080 18800

# helper 起来后才算健康（noVNC 端口单独由 compose 探活）
HEALTHCHECK --interval=20s --timeout=5s --start-period=30s --retries=5 \
    CMD python3 -c "import sys,urllib.request; sys.exit(0 if urllib.request.urlopen('http://127.0.0.1:18800/health', timeout=3).status == 200 else 1)"

ENTRYPOINT ["/opt/browser-handoff/entrypoint.sh"]
