# AIAS-docker

**AIAS 8.0 的部署仓库**：Compose 编排、一键部署 / 回滚 / 健康检查、Nginx、Prometheus 监控。

源码在独立仓库 [aptes-set/AIAS](https://github.com/aptes-set/AIAS)，两个仓库**必须放在同级目录**（部署脚本默认去 `..\AIAS` 找源码）。

> 版本对应：源码仓 `v8.0.0` ↔ 本仓 `v8.0.0`。
> 镜像标签与源码版本一致：`aias/backend:8.0`、`aias/ai-platform:8.0`、`aias/engine:8.0`、`aias/sandbox-runner:8.0`、`aias/frontend:8.0`。

> ⚠️ 仅用于**已获授权**的目标或你自己的实验环境。整套服务面向单机内网部署，不对公网开放。

---

## 一条命令起栈

前提：Docker Desktop（含 Compose v2）、Git、磁盘 ≥ 20 GB。

**Windows**

```powershell
git clone https://github.com/aptes-set/AIAS.git
git clone https://github.com/aptes-set/AIAS-docker.git
cd AIAS-docker
.\deploy.ps1
```

**Linux / macOS**

```bash
git clone https://github.com/aptes-set/AIAS.git
git clone https://github.com/aptes-set/AIAS-docker.git
cd AIAS-docker
./deploy.sh
```

脚本自动完成：环境检测 → Docker 检测 → 生成随机凭据 → 取源码 → 构建镜像 → 初始化数据库（含升级前备份）→ 启动 → 健康检查 → 打印地址与管理员密码。**首次 10–20 分钟**。

完整的部署、配置、排错、内网开放步骤见源码仓的 **[QUICKSTART.md](https://github.com/aptes-set/AIAS/blob/main/QUICKSTART.md)**。

---

## 服务组成

```text
frontend       aias-frontend       Vue 3 + Nginx（80 / 443）
backend        aias-backend        Spring Boot 4.1.2（Flyway 建库 + admin 自举）
ai             aias-ai             FastAPI / LLM-Core（内置）
engine         aias-engine         Python 扫描引擎
engine-tools   aias-engine-tools   nuclei / sqlmap / nikto / trivy / kube-bench 侧车
sandbox        aias-sandbox        sandbox-runner

mysql          aias-mysql          MySQL 8.0
redis          aias-redis          Redis 7
rabbitmq       aias-rabbitmq       RabbitMQ 3
qdrant         aias-qdrant         Qdrant 1.12.4
```

共 10 个服务：6 个业务 + 4 个基础设施。Nginx 在 frontend 容器内，不是独立服务。

---

## 端口

| 端口 | 绑定 | 用途 |
|---|---|---|
| `80` / `443` | `0.0.0.0` | 前端 + 反向代理（对内网开放） |
| `3307` → 3306 | `127.0.0.1` | MySQL（仅本机调试用） |
| `18082` → 8080 | `127.0.0.1` | 后端直连（仅本机调试用） |

数据库和后端管理端口**只绑本机**，这是有意的：对外只暴露 80/443。

---

## 检查

```powershell
docker compose ps
docker compose logs -f aias-backend
docker compose logs --tail=200 aias-ai
```

访问：

```text
http://127.0.0.1/            本机
http://<内网IP>/             同内网其它机器
https://<内网IP>/            自签名证书，浏览器提示风险点"继续"
```

默认账号 `admin`，密码由部署脚本随机生成并打印（也在 `.env` 的 `ADMIN_PASSWORD`），首次登录强制改密。

---

## 停止与数据

```powershell
docker compose down          # 停服务，保留数据
.\quickstart.ps1 -Down       # 等价入口
.\quickstart.ps1 -Reset      # 停并删数据卷（丢库，慎用）
```

**不要手动删除这些卷：**

```text
mysql_data      redis_data      rabbitmq_data      qdrant_data
sentinel_ai_pylibs              sx_task_workspaces
```

删 `mysql_data` = 丢数据库。

---

## 备份、升级、回滚

```powershell
# 备份数据库（upgrade 时 deploy 脚本也会自动 dump 一次）
.\backup-db.ps1

# 升级
cd AIAS-docker; git pull
cd ..\AIAS;     git pull
cd ..\AIAS-docker; .\deploy.ps1

# 回滚（依赖旧镜像标签 + 数据库备份）
.\rollback.sh
```

回滚前确认三件事：旧镜像还在（`docker images | findstr rollback`）、数据库备份可用、旧的 compose / `.env` 未被覆盖。

---

## 关键环境变量

配置写在 `.env`（由 `env/.env.example` 生成，首次部署自动填随机值）。

| 变量 | 作用 |
|---|---|
| `SOURCE_DIR` | 源码目录（默认 `../AIAS`） |
| `MYSQL_DATABASE` / `MYSQL_USER` / `MYSQL_PASSWORD` / `MYSQL_ROOT_PASSWORD` | 数据库 |
| `REDIS_PASSWORD` / `RABBITMQ_DEFAULT_PASS` | 缓存与队列 |
| `JWT_SECRET` | 后端签名密钥（≥32 字节） |
| `AI_CONFIG_ENCRYPT_KEY` | 敏感字段 AES-256-GCM 主密钥（backend 与 ai 必须一致） |
| `INTERNAL_API_TOKEN` | 内部接口 `X-Internal-Token` |
| `CORS_ALLOWED_ORIGINS` | 允许的前端来源，**开放内网访问时必须加内网地址** |
| `ADMIN_PASSWORD` / `ADMIN_PASSWORD_HASH` | 空库时的初始管理员（后者优先，BCrypt 摘要） |
| `OPENAI_API_KEY` / `OPENAI_BASE_URL` / `LLM_MODEL` | 模型接入（BYOK，留空则离线确定性模式） |

`.env` 含真实凭据，**不能提交 Git**。

---

## 开放内网访问（默认只本机）

三处必须同时改，少一处就会遇到"页面能开但接口 403 / CORS 报错"：

1. `.env` 的 `CORS_ALLOWED_ORIGINS` 加上 `http://<内网IP>`
2. 确认 `docker-compose.yml` 里 frontend 是 `80:80`
3. 防火墙放行 80/443，**不要**把 3307 / 18082 放出去

改完重建：`docker compose up -d --force-recreate backend frontend`。

---

## 已知边界

- 单机内网、单租户、不对公网开放；不做多租户隔离。
- AI 能力依赖模型 Key（BYOK）；无 Key 时进入确定性离线模式，效果显著下降。
- phar / cmdi 用模拟靶场，判据一致但不构成真实 RCE 证据。
- 完整清单见源码仓 [docs/00-LIMITS-AND-EXCLUSIONS.md](https://github.com/aptes-set/AIAS/blob/main/docs/00-LIMITS-AND-EXCLUSIONS.md)。

---

## License

Apache License 2.0，见源码仓 [LICENSE](https://github.com/aptes-set/AIAS/blob/main/LICENSE)。
