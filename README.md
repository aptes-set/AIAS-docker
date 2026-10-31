# AIAS 7.0 Docker 部署仓库

本仓库承载 AIAS 7.0 的全部部署资产：编排文件、一键部署/回滚/健康检查脚本、
数据库初始化、Prometheus 告警与 Nginx 配置。**业务源码位于独立仓库
`sentinel/`**，本仓库通过 `.env` 中的 `SOURCE_DIR` 变量引用它。

> 从 Sentinel-X 5.0/6.0 升级到 AIAS 7.0，见源码仓库
> [docs/upgrade/AIAS_7.0_upgrade.md](../sentinel/docs/upgrade/AIAS_7.0_upgrade.md)。

## 零、一条命令启动（AIAS 7.0 推荐）

```powershell
# Windows
.\quickstart.ps1
# Linux / macOS / WSL
./quickstart.sh
```

首次运行会自动生成随机 `.env`（数据库/Redis/MQ/JWT/AES/内部 token + 管理员密码）、
构建镜像、启动 8 容器、等待 backend healthy，最后打印 `https://localhost` 与
admin 密码。详细说明与离线部署见 `../sentinel/docs/ONE-CLICK-DEPLOY.md`。

推荐目录布局（部署仓库与源码仓库同级）：

```
D:\projects\
├── sentinel-docker\       # 本仓库（部署）
└── sentinel\              # 源码仓库（backend/frontend/ai-platform/engine）
```

也支持 `projects/sentinel` 嵌套布局；quickstart 会自动探测，或在 `.env` 显式设置
`SOURCE_DIR=../sentinel`。

## 文件总览

| 文件/目录 | 说明 |
| --- | --- |
| `docker-compose.yml` | 主编排：MySQL / Redis / RabbitMQ / backend / engine / ai-platform / qdrant / frontend |
| `docker-compose.monitoring.yml` | 监控扩展：Prometheus + Grafana |
| `deploy.sh` | Linux 一键部署（Ubuntu / Debian / CentOS / Rocky） |
| `deploy.ps1` | Windows 一键部署（PowerShell 5.1+，需 Docker Desktop） |
| `quickstart.sh` / `quickstart.ps1` | 零配置一条命令（自动生成 .env + 构建 + 健康检查） |
| `rollback.sh` | 一键回滚（镜像 / 数据库 / 配置 / 源码版本） |
| `health-check.sh` | 健康检查（容器状态 + HTTP + MySQL/Redis，PASS/FAIL） |
| `mysql/` | `init.sql` 建库建表；`90-admin-user.sh` 创建 admin 账号 |
| `prometheus/` | 抓取配置与告警规则 |
| `nginx/` | 前端运行时 Nginx 配置（挂载覆盖镜像内配置） |
| `env/` | `.env.example` 开发模板；`.env.production` 生产模板 |
| `backups/` | 运行时产物：数据库快照、部署记录（不入 Git） |
| `certs/` | TLS 证书（不入 Git；缺失时自动生成自签名证书） |

## 一、Docker 安装

### Ubuntu / Debian

```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg git openssl
# 方式一：发行版仓库
sudo apt-get install -y docker.io docker-compose-plugin
# 方式二：官方源（版本更新）
curl -fsSL https://get.docker.com -o /tmp/get-docker.sh && sh /tmp/get-docker.sh
sudo systemctl enable --now docker
```

### CentOS / Rocky / AlmaLinux

```bash
sudo dnf -y install dnf-plugins-core git openssl curl
sudo dnf config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
sudo systemctl enable --now docker
```

### Windows

安装 [Docker Desktop](https://www.docker.com/products/docker-desktop/)（含 Compose v2）
与 [Git for Windows](https://git-scm.com/download/win)，使用 `deploy.ps1` 部署。

安装后验证，并将当前用户加入 docker 组（免 sudo，重新登录生效）：

```bash
docker info && docker compose version
sudo usermod -aG docker "$USER"
```

## 二、依赖安装

服务器最低要求：

| 项 | 要求 |
| --- | --- |
| 操作系统 | Ubuntu 20.04+ / Debian 11+ / CentOS 8+ / Rocky 8+（Windows 需 Docker Desktop） |
| 硬件 | 2 核 CPU / 4GB 内存（建议 8GB）/ 磁盘剩余 ≥ 20GB |
| 软件依赖 | Docker 24+ / Compose v2.20+ / git / curl / openssl |
| 端口 | 80、443 对外；8080 仅本机回环；其余容器内部互通 |

安装 Git 等基础依赖：

```bash
sudo apt-get install -y git curl openssl     # Debian/Ubuntu
sudo dnf  install -y git curl openssl        # CentOS/Rocky
```

部署前可执行环境预检（源码仓库 `scripts/check_environment.py`）：

```bash
python3 scripts/check_environment.py    # 逐项 PASS/FAIL，含端口与磁盘检查
```

## 三、代码下载

```bash
mkdir -p /opt/sentinel && cd /opt/sentinel
git clone <部署仓库地址> sentinel-docker
git clone <源码仓库地址> projects              # 或交给 deploy.sh 自动克隆
cd sentinel-docker
```

> `deploy.sh` 会在源码目录缺失时自动执行
> `git clone --depth 1 https://gitee.com/aptes-906/sentinel.git ../projects`。

## 四、环境配置

```bash
# 方式一（推荐）：deploy.sh 自动生成全部强随机凭据
./deploy.sh

# 方式二：手工配置
cp env/.env.example .env
vi .env    # 替换全部 ChangeMe_ 占位符；生产环境参考 env/.env.production
```

关键环境变量：

| 变量 | 说明 |
| --- | --- |
| `SOURCE_DIR` | 源码仓库相对路径，默认 `../projects` |
| `MYSQL_ROOT_PASSWORD` / `MYSQL_PASSWORD` | 数据库凭据（随机强密码） |
| `REDIS_PASSWORD` / `RABBITMQ_DEFAULT_PASS` | 中间件凭据 |
| `JWT_SECRET` | ≥ 32 字节随机串 |
| `CORS_ALLOWED_ORIGINS` | 生产必须改为正式域名，禁止 `*` |
| `ADMIN_PASSWORD` / `ADMIN_PASSWORD_HASH` | 管理员初始密码（deploy 脚本自动生成） |
| `OPENAI_API_KEY` 等 | AI 中台 LLM 配置（可选，未配置自动降级规则引擎） |

`.env` 含真实密钥，**绝对不能提交 Git**（已被 .gitignore 排除）。

## 五、启动

```bash
chmod +x deploy.sh health-check.sh rollback.sh
./deploy.sh
```

`deploy.sh` 自动完成九步：环境检测 → Docker 检测（缺失时引导/自动安装）→ 生成 `.env` →
拉取源码 → 构建镜像（升级前自动备份旧镜像标签）→ 初始化数据库（升级前自动备份）→
启动服务 → 健康检查 → 输出访问地址。

成功后输出：

```
访问地址      : https://localhost        （自签名证书，浏览器提示风险请继续）
局域网访问    : https://<服务器IP>
管理员账号    : admin
初始密码      : <见 .env 的 ADMIN_PASSWORD，仅首次登录，会强制改密>
```

Windows 环境执行：`.\deploy.ps1`。

手动启停：

```bash
docker compose up -d          # 启动全部
docker compose down           # 停止（保留数据卷）
docker compose ps             # 状态
```

## 六、日志查看

```bash
docker compose logs -f backend            # 跟随后端日志
docker compose logs --tail=200 engine     # 引擎最近 200 行
docker compose logs -f ai-platform        # AI 中台
docker logs -f sentinel-frontend          # 按容器名查看
ls backups/                               # 部署快照与数据库备份
./health-check.sh                         # 全栈健康检查（PASS/FAIL）
```

## 七、升级

```bash
cd sentinel-docker
git pull                                  # 更新部署仓库
git -C ../projects pull                    # 更新源码仓库
./deploy.sh                               # 自动：备份旧镜像标签 + 备份数据库 + 重建
./health-check.sh
```

升级说明见源码仓库
`docs/upgrade/AIAS_7.0_upgrade.md`。

## 八、备份

```bash
# 数据库全量备份（业务库）
docker exec sentinel-mysql sh -c \
  'exec mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --single-transaction --routines --triggers --databases "$MYSQL_DATABASE"' \
  | gzip > backups/db/manual_$(date +%Y%m%d_%H%M%S).sql.gz

# 也可使用源码仓库自带的备份脚本
../projects/scripts/backup-db.sh

# 导出当前镜像（离线归档，可选）
docker save aias/backend:7.0 | gzip > backups/images/backend_7.0.tar.gz
```

建议策略：每日定时备份 `backups/db/`，并同步到外部存储；`backups/`、`certs/`、`.env`
均不入 Git，属服务器本地资产。

## 九、恢复

```bash
# 1. 一键回滚到上一版本（镜像 + 数据库 + 配置 + 源码版本）
./rollback.sh            # 回滚前自动对当前库做安全快照

# 2. 仅恢复数据库
./rollback.sh --db-only

# 3. 手工导入指定备份
gunzip -c backups/db/manual_20260101_000000.sql.gz | \
  docker exec -i sentinel-mysql sh -c \
  'exec mysql -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE"'

# 4. 恢复后健康检查
./health-check.sh
```

> 注意：数据库恢复会覆盖现有数据，请在业务低峰执行；`rollback.sh`
> 依赖 `backups/last-deploy.env` 与 `backups/db/pre_upgrade_*.sql.gz`，
> 请勿手工删除。

## 十、监控告警（可选）

```bash
docker compose -f docker-compose.yml -f docker-compose.monitoring.yml up -d prometheus grafana
# Prometheus: http://127.0.0.1:9090    Grafana: http://127.0.0.1:3000
```

抓取配置 `prometheus/prometheus.yml`，告警规则 `prometheus/alerts.yml`
（引擎离线、队列积压、服务宕机等）。两个端口仅绑定 127.0.0.1，公网访问请置于
反向代理并加认证之后。

## 常见问题

| 现象 | 处理 |
| --- | --- |
| 端口 80/443 被占用 | `sudo ss -lptn 'sport = :80'` 排查占用进程，或修改 compose 端口映射 |
| backend 反复重启 | `docker compose logs backend`；多为数据库未就绪或 `.env` 凭据与数据卷不一致 |
| 首次构建慢 | 正常现象（下载依赖层），后续构建命中缓存 |
| 构建找不到源码 | 检查 `.env` 的 `SOURCE_DIR` 是否指向含 `sentinel/pom.xml` 的目录 |
| 忘记 admin 密码 | 删除 `mysql_data` 卷重建（**清空业务数据**），或由管理员在库内重置 |
