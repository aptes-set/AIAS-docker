# =============================================================
# 离线/弱网下的"产物覆盖"镜像构建（不依赖 npm/maven 联网）
#
# 为什么存在：当前环境 Docker Hub 直连不可用，`docker compose build` 会在
# `npm install` / `mvn dependency:go-offline` 阶段失败。但产物（jar / dist）
# 可以在宿主机上离线构建出来，覆盖进既有镜像即可得到等价镜像。
#
# 注意：构建上下文是**暂存目录**（仓库 .dockerignore 会排除 target/ 和 dist/），
# 由 scripts/build-images-offline.ps1 负责准备，不手敲。
#
# 用法（在 sentinel-docker 目录）：
#   powershell -File ..\sentinel\scripts\build-images-offline.ps1
#
# 这是**等价**而非**可复现**构建（基础层沿用当前镜像）；对外发布请用标准 Dockerfile。
# -------------------------------------------------------------
FROM sentinel-x/backend:4.0
COPY app.jar /app/app.jar
