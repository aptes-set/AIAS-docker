# 前端：用宿主 `npx vite build` 产出的 dist 覆盖（nginx 配置/entrypoint 沿用基础镜像）
FROM sentinel-x/frontend:4.0
COPY dist /usr/share/nginx/html
