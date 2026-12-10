# AIAS 7.0 部署方案（本地 / 内网 / 公网）

本文件只讲**部署差异**与**故障处理**；架构与运维命令见 `README.md`。

## 1. 三种环境

| 维度 | 本地开发 | 内网/单机 | 公网 |
|---|---|---|---|
| 访问地址 | `https://localhost` | `https://<内网IP>` | `https://<域名>` |
| TLS | 自签（frontend 自动生成） | 自签或内部 CA | **必须** CA 签发证书 |
| 端口暴露 | 80/443 绑 0.0.0.0；8080 只绑 127.0.0.1 | 同左 | 只暴露 443；80 跳转；8080 不发布 |
| CORS | `https://localhost,http://localhost` | 内网地址 | 仅正式域名 |
| 管理员密码 | `.env` 随机 | `.env` 随机 | `.env` 随机 + 首登改密 |
| 数据备份 | 可选 | 每日 | 每日 + 异地 |
| 建议 compose | `docker-compose.yml` | 同左 | 同左 + 反代（Nginx/Traefik） |

## 2. 公网部署要点

1. **域名与证书**
   - 把证书放到 `certs/fullchain.pem`、`certs/privkey.pem` 后重启 frontend；
   - 或在前置 Nginx/Traefik 终止 TLS，本栈只暴露 443 到内网。
2. **CORS**：`.env` 的 `CORS_ALLOWED_ORIGINS` 改成 `https://your-domain`，否则浏览器登录会被拦。
3. **不要发布 8080**：`docker-compose.yml` 里 backend 端口映射是 `127.0.0.1:8080:8080`，保持只绑本机。
4. **管理员密码**：首次部署后立即登录改密；忘记密码用
   `.\reset-admin-password.ps1`（Linux: `./reset-admin-password.sh`）。
5. **备份**：`.\backup-db.ps1`（或 rollback.sh 的 dump 段），备份文件含 `--default-character-set=utf8mb4`。

## 3. 本地/内网部署

```powershell
cd D:\projects\AIAS-docker
copy .env.example .env      # 首次
powershell -ExecutionPolicy Bypass -File .\deploy.ps1
```

- 默认访问 `https://localhost`（自签证书，浏览器点「继续」）。
- 完全离线：镜像已在本机时加 `-SkipSourceUpdate`（不拉源码/不 build），部署脚本不会联网。
- 管理员初始密码在 `.env` 的 `ADMIN_PASSWORD`，部署结束会打印。

## 4. 库结构与管理员账号流程（重要，P0-1 后改版）

**库结构唯一来源是 backend Flyway**（`backend/src/main/resources/db/migration`，V1..V23）。
MySQL 容器不再挂 `init.sql`：空 volume 时 backend 启动即全量建表，admin 由
`AdminAccountInitializer` 在 Flyway 之后创建。设计仍是「**随机密码 + 首登强制改密**」：

1. `deploy` 生成随机 `ADMIN_PASSWORD` 写入 `.env`；
2. backend 启动、Flyway 建表完成后，`AdminAccountInitializer` 检查 `admin`：
   - 存在 → 什么都不做（绝不覆盖既有密码）；
   - 不存在 → 用 `ADMIN_PASSWORD_HASH`（BCrypt 摘要，优先）或 `ADMIN_PASSWORD`（启动时哈希）创建；
     两者都没有 → 生成随机密码并提示用 `reset-admin-password` 重置，明文不进日志；
3. `user_role` 自动补 `role_id=1 (ADMIN)`；
4. 新账号 `must_change_password=1`，登录后必须先改密（改密前业务接口一律 403）。

**常见故障**：

| 现象 | 原因 | 处理 |
|---|---|---|
| admin 密码不对 | 已有数据库里 admin 已存在，首次自举不会覆盖 | `.\reset-admin-password.ps1` |
| `admin 自举失败` 或表不存在 | Flyway 没跑完 / 数据源连错库 | `docker logs aias-backend --tail 100`，确认 `flyway_schema_history` 有 7 条成功记录 |
| 登录 401 但密码确认无误 | 验证码/限流/账号被锁 | `docker logs aias-backend --tail 100` |
| 首次登录被要求改密 | 设计行为 | 改密后重新登录 |

**离线重置原理**：`reset-admin-password` 直接把 `ADMIN_PASSWORD_HASH` 写库 + 重建 backend；
不依赖 bcrypt/pip/网络。

**空 volume 部署验收**（改完部署链必须跑）：

```powershell
cd D:\projects\AIAS
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\verify-fresh-deploy.ps1
```

## 5. 数据库乱码 / Illegal mix of collations

根因有两类：

1. **建库时机**：`MYSQL_DATABASE` 会让 entrypoint 先建库，用 MySQL 8 默认 `utf8mb4_0900_ai_ci`；
   `CREATE DATABASE IF NOT EXISTS` 不会纠正 → 已在新版 `init.sql` 里加 `ALTER DATABASE` 兜底。
2. **表/列未显式 COLLATE**：个别表只写 `DEFAULT CHARSET=utf8mb4`，会继承库默认；
   新库已全部显式 `COLLATE=utf8mb4_unicode_ci`。

**已有库修复**：

```powershell
cd D:\projects\AIAS-docker
.\fix-charset.ps1 -DryRun   # 先看哪些表不一致
.\fix-charset.ps1           # 执行 ALTER DATABASE + 每表 CONVERT
```

导入/导出统一加 `--default-character-set=utf8mb4`（`rollback.sh` 已加）。

## 6. 离线部署清单

- 镜像：`aias/{backend,frontend,ai-platform,engine}:7.0` 已在本机；
- 源码：`SOURCE_DIR` 指向本机仓库；
- 引擎工具：`engine/bin` 与 `engine/trivy-cache` 为构建输入，不随 git 分发；
- 依赖：MySQL/Redis/RabbitMQ/Qdrant 镜像需预先 `docker save/load`。

## 7. 验收

```powershell
docker compose ps                    # 全部 Up / healthy
curl.exe -s http://127.0.0.1:8080/actuator/health
.\health-check.sh                    # Git Bash
```

## 8. Docker Hub 不可达（registry-1.docker.io 000）

现象：docker pull 超时，浏览器/curl 正常。

根因：宿主代理（Clash 等）只接管了应用层流量，**Docker daemon 仍走直连**。

两种修法：

1. **给 daemon 配代理**（推荐，一次到位）
   Docker Desktop → Settings → Resources → Proxies → Manual，HTTP/HTTPS 都填
   http://127.0.0.1:7897，Apply & Restart。
2. **用镜像源**（不改 daemon，适合本机临时）
   `powershell
   docker pull docker.m.daocloud.io/kindest/node:v1.30.0
   docker tag docker.m.daocloud.io/kindest/node:v1.30.0 kindest/node:v1.30.0
   `
   可用源：docker.m.daocloud.io、docker.1ms.run、docker.xuanyuan.me。

CP-7 真实实验室即用方案 2 完成（kind + registry + trivy，见 scripts/cp7_live_lab.ps1）。

## 9. OOB DNS 回连前置（N-15）

OOB 的 DNS 回调监听在 **5353/UDP**（ai-platform 非 root，绑不了 53）。生产必须
前置 **DNAT 53→5353**，或把 `<token>.oob.<domain>` 解析到 5353，否则盲打类漏洞
（SSRF/盲注/Log4j）拿不到 DNS 回连证据。

完整步骤、compose 端口映射示例与自检命令（`dig` / Windows `Resolve-DnsName`）
见 [`DEPLOY.md` 第 1 节](DEPLOY.md#1-oob-dns-回连n-15)。
