# AIAS 8.0 Docker 部署仓库

本仓库承载 AIAS 8.0 的部署资产：Compose 编排、一键部署/回滚/健康检查、数据库初始化、Nginx、Prometheus。

业务源码位于同级仓库：

```text
D:\projects\AIAS
D:\projects\AIAS-docker
```

> 版本对应：源码仓库 tag `v8.0.0` ↔ 本仓库 tag `v8.0.0`。
> 已知偏差：Compose 与部署脚本里的**镜像 tag 仍写作 `7.0`**（`aias/backend:7.0` 等），
> 属历史命名，未随 8.0 改名；对齐工作排在下一批（一键部署口径对齐），当前不影响部署。

> 当前状态以源码仓库 [docs/STATE-MASTER.md](../AIAS/docs/STATE-MASTER.md) 为准。
> 本仓库只负责部署，不重复定义项目完成度。

---

## 1. 服务组成

```text
frontend       aias-frontend       Vue 3 + Nginx
backend        aias-backend        Spring Boot 4.1.2（Flyway 建库 + admin 自举）
ai             aias-ai             FastAPI / LLM-Core
engine         aias-engine         Python 扫描引擎
engine-tools   aias-engine-tools   nuclei/sqlmap/nikto/protocol_probe/trivy/kube-bench 侧车
sandbox        aias-sandbox        sandbox-runner

mysql          aias-mysql          MySQL 8.0
redis          aias-redis          Redis 7
rabbitmq       aias-rabbitmq       RabbitMQ 3
qdrant         aias-qdrant         Qdrant 1.12.4
```

共 10 个服务：6 个业务 + 4 个基础设施。  
Nginx 在 frontend 容器内，不是独立服务；`migration/` 是迁移目录，不是业务服务。

> P0-1/P0-3（2026-12-08）：`engine-tools` 已并入默认 compose；MySQL 容器不再执行建表脚本，
> 库结构与 admin 账号由 backend（Flyway + AdminAccountInitializer）负责，详见
> [mysql/README.md](mysql/README.md)。

---

## 2. 一条命令启动

Windows：

```powershell
cd D:\projects\AIAS-docker
Copy-Item .env.example .env   # 首次
.\quickstart.ps1
```

Linux / macOS / WSL：

```bash
cd AIAS-docker
cp .env.example .env
./quickstart.sh
```

首次会生成随机 `.env`，构建镜像，启动 10 个服务（含 engine-tools），等待 backend healthy，并打印 `https://localhost` 与管理员初始密码。

空 volume 部署（Flyway 全量建表 + admin 自举）单独验收：

```powershell
cd D:\projects\AIAS
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\verify-fresh-deploy.ps1
```

---

## 3. 检查

```powershell
docker compose ps
docker compose logs -f aias-backend
docker compose logs -f aias-ai
docker compose logs --tail=200 aias-engine
.\health-check.sh
```

访问：

```text
http://localhost/
https://localhost/
```

---

## 4. 停止与数据

```powershell
docker compose down
```

不要删除数据卷：

```text
mysql_data
redis_data
rabbitmq_data
qdrant_data
sentinel_ai_pylibs
sx_task_workspaces
```

删除 `mysql_data` 会丢数据库。

---

## 5. 升级

```powershell
cd D:\projects\AIAS-docker
git pull
git -C ..\AIAS pull
.\deploy.ps1
.\health-check.sh
```

升级前：

```text
备份 MySQL
备份 .env / compose
保留旧镜像标签
确认回滚路径
```

---

## 6. 回滚

```powershell
.\rollback.sh
```

回滚前确认：

```text
旧镜像仍存在
数据库备份可用
旧 compose/.env 仍在
```

---

## 7. 关键环境变量

```text
SOURCE_DIR
MYSQL_DATABASE
MYSQL_ROOT_PASSWORD / MYSQL_PASSWORD
REDIS_PASSWORD
RABBITMQ_DEFAULT_PASS
JWT_SECRET
AI_CONFIG_ENCRYPT_KEY
INTERNAL_API_TOKEN
CORS_ALLOWED_ORIGINS
ADMIN_PASSWORD            # 空库时由 backend 自举 admin 用；must_change_password=1
ADMIN_PASSWORD_HASH       # 可选，BCrypt 摘要，优先于 ADMIN_PASSWORD
ENGINE_TOOLS_URL          # 默认 http://engine-tools:8081（默认栈已含该服务）
OPENAI_API_KEY / OPENAI_BASE_URL / LLM_MODEL
```

`.env` 含真实密钥，不能提交 Git。

---

## 8. 当前边界

- 当前是原型/内部演示，不是生产级部署。
- Docker/E2E 本轮已复跑：空 volume 部署 16/16、真实栈 E2E 54/54、engine-tools healthy；但 P5–P11 能力仍未完成，不能按生产可发布宣传。
- AI 服务当前要求 BYOK；未配置用户 Key 时任务会返回错误，不静默回退。
- 详细已知问题见 [docs/00-CURRENT-STATE.md](../AIAS/docs/00-CURRENT-STATE.md)。
