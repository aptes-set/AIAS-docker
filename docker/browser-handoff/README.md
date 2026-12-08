# P2-07 浏览器交接（模式 B：服务器 noVNC）

独立 compose 文件，**不修改** `docker-compose.yml` 主文件。

## 组成

| 组件 | 作用 |
| --- | --- |
| Xvfb | 容器内虚拟屏 `:99`，让 Playwright 能跑有头浏览器 |
| x11vnc | 把 `:99` 转成 VNC（仅监听容器内 5900） |
| noVNC / websockify | 把 VNC 转成网页，端口 6080 |
| auth-browser-helper | 仓库 `tools/auth-browser-helper.py`（只读挂载），任务绑定 + 刷脸检测 |

## 启动

```bash
cd AIAS-docker
docker compose -f docker-compose.browser.yml --profile browser up -d --build
# 打开（建议本机/跳板机端口转发，不要直接暴露公网）
# http://127.0.0.1:6080/vnc.html?autoconnect=1&resize=scale
```

停止：

```bash
docker compose -f docker-compose.browser.yml --profile browser down
```

## 与 AI 服务对接

helper 端口 `18800` 暴露在宿主机 `127.0.0.1`：

- Windows/macOS 宿主机上的容器：`browser.helper.url=http://host.docker.internal:18800`
  （`BrowserHelperClient` 默认值就是它）；
- Linux 宿主机：给 ai-platform 服务加 `extra_hosts: ["host.docker.internal:host-gateway"]`，
  或直接把 `browser.helper.url` 指到宿主机内网 IP。

## 安全

- noVNC **无密码**且明文 HTTP：compose 里端口已绑定 `127.0.0.1`，如需远程使用请走 SSH 隧道
  （`ssh -L 6080:127.0.0.1:6080 user@server`），不要映射到 0.0.0.0；
- 账号密码由操作者在浏览器画面里输入，只存在于容器内的浏览器会话中，不经过 AI 后端/数据库；
- helper 的 `/open` 必须带 `task_id`，`/status`、`/close` 校验同一 `task_id`，跨任务 403。
