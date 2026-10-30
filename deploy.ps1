# =============================================================
# Sentinel-X V4.0 一键部署脚本（Windows / PowerShell 5.1+）
#
# 流程：环境检测 -> Docker 检测 -> 创建环境变量 -> 拉取源码
#       -> 构建镜像 -> 初始化数据库 -> 启动服务 -> 健康检查 -> 输出访问地址
# 用法：.\deploy.ps1 [-SourceDir <源码仓库路径>]
# 依赖：Docker Desktop（含 Compose v2）、Git for Windows
# =============================================================
[CmdletBinding()]
param(
    [string]$SourceDir = ""
)

$ErrorActionPreference = "Stop"
Set-Location -LiteralPath $PSScriptRoot

function Write-Info { param([string]$Msg) Write-Host "[deploy] $Msg" -ForegroundColor Green }
function Write-Warn2 { param([string]$Msg) Write-Host "[deploy] $Msg" -ForegroundColor Yellow }
function Die { param([string]$Msg) Write-Host "[deploy][错误] $Msg" -ForegroundColor Red; exit 1 }
function Write-Step { param([string]$Msg) Write-Host "`n========== $Msg ==========`n" -ForegroundColor Cyan }
function Compose { docker compose @args }

$Ts = Get-Date -Format "yyyyMMdd_HHmmss"
New-Item -ItemType Directory -Force -Path "backups\db", "backups\images" | Out-Null

# =============================================================
# 1/9 环境检测
# =============================================================
Write-Step "1/9 环境检测"
Write-Info "操作系统: $([System.Environment]::OSVersion.VersionString)"

foreach ($cmd in @("git", "docker")) {
    if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) {
        Die "缺少依赖: $cmd（请先安装 Git for Windows / Docker Desktop）"
    }
}

$drive = (Get-Item $PSScriptRoot).PSDrive
$freeGb = [math]::Round($drive.Free / 1GB, 1)
if ($freeGb -lt 20) { Die "磁盘剩余空间不足 20GB（当前 $freeGb GB）" }
Write-Info "git 检查通过；磁盘 $($drive.Name) 剩余 $freeGb GB"

# =============================================================
# 2/9 Docker 检测
# =============================================================
Write-Step "2/9 Docker 检测"
docker info 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    Die "Docker 未运行。请启动 Docker Desktop 后重试（安装地址: https://www.docker.com/products/docker-desktop/）"
}
docker compose version 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    Die "未检测到 Docker Compose v2，请升级 Docker Desktop"
}
Write-Info "Docker 环境检查通过"

# =============================================================
# 3/9 创建环境变量
# =============================================================
Write-Step "3/9 创建环境变量"

function Get-RandomB64 {
    param([int]$Bytes = 32)
    $buf = New-Object byte[] $Bytes
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($buf)
    [Convert]::ToBase64String($buf)
}

function Set-EnvVar {
    # 以 UTF-8 无 BOM 重写 .env（BOM 会破坏 docker compose 变量解析）
    param([string]$Key, [string]$Value)
    $path = Join-Path $PSScriptRoot ".env"
    $content = if (Test-Path $path) { [System.IO.File]::ReadAllText($path) } else { "" }
    if ($content -match "(?m)^$Key=") {
        $content = $content -replace "(?m)^$Key=.*", "$Key=$Value"
    } else {
        if ($content -ne "" -and -not $content.EndsWith("`n")) { $content += "`r`n" }
        $content += "$Key=$Value`r`n"
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($path, $content, $utf8NoBom)
}

if (-not (Test-Path ".env")) {
    Copy-Item "env\.env.example" ".env"
    Write-Info "已从 env/.env.example 生成 .env"
} else {
    Write-Info "检测到已有 .env，保留现有人工配置"
    Copy-Item ".env" ".env.bak-$Ts"
    Write-Info "原 .env 已备份为 .env.bak-$Ts"
}

# 探测源码目录：优先同级 projects，其次旧目录名 sentinel-projects / 内嵌部署
if (-not $SourceDir) {
    if (Test-Path "..\projects\sentinel-x") { $SourceDir = "..\projects" }
    elseif (Test-Path "..\sentinel-projects\sentinel-x") { $SourceDir = "..\sentinel-projects" }
    elseif (Test-Path "..\sentinel-x") { $SourceDir = ".." }
    elseif (Test-Path ".\projects\sentinel-x") { $SourceDir = ".\projects" }
    elseif (Test-Path ".\sentinel-projects\sentinel-x") { $SourceDir = ".\sentinel-projects" }
    else { $SourceDir = "..\projects" }
}
Set-EnvVar -Key "SOURCE_DIR" -Value ($SourceDir -replace "\\", "/")
Write-Info "源码目录: $SourceDir"

$filled = $false
foreach ($key in @("MYSQL_ROOT_PASSWORD", "MYSQL_PASSWORD", "REDIS_PASSWORD", "RABBITMQ_DEFAULT_PASS")) {
    $hits = @(Select-String -Path ".env" -Pattern "^$key=($|ChangeMe_)")
    if ($hits.Count -gt 0) { Set-EnvVar -Key $key -Value (Get-RandomB64 32); $filled = $true }
}
$jwtHits = @(Select-String -Path ".env" -Pattern "^JWT_SECRET=($|ChangeMe_)")
if ($jwtHits.Count -gt 0) {
    Set-EnvVar -Key "JWT_SECRET" -Value (Get-RandomB64 64)   # JWT 至少 32 字节
    $filled = $true
}
if ($filled) { Write-Info "已填充强随机密码 / JWT Secret（请妥善保管，勿提交 Git）" }

$adminHits = @(Select-String -Path ".env" -Pattern "^ADMIN_PASSWORD=.+")
if ($adminHits.Count -eq 0) {
    Write-Info "正在生成随机管理员初始密码..."
    Set-EnvVar -Key "ADMIN_PASSWORD" -Value (Get-RandomB64 18)
}
# 管理员密码：统一走"占位密码 + backend 启动重哈希"的离线路径，
# 不依赖 pip/网络（旧实现用 python:3.11-slim + pip install bcrypt，离线部署必失败）。
# 已有数据库时 init 脚本不会重跑，管理员密码以库里为准；忘记密码用
#   .\reset-admin-password.ps1
# 重置即可。
$hashHits = @(Select-String -Path ".env" -Pattern "^ADMIN_PASSWORD_HASH=.+")
if ($hashHits.Count -gt 0) {
    Write-Info "检测到 ADMIN_PASSWORD_HASH：使用 BCrypt 摘要模式（跳过占位密码）"
} else {
    Write-Info "管理员密码使用占位模式（离线可用）：MySQL 写入占位值，backend 启动时用 ADMIN_PASSWORD 重哈希"
}

Write-Step "4/9 拉取源码"
$sourceRepoUrl = if ($env:SENTINEL_SOURCE_REPO_URL) { $env:SENTINEL_SOURCE_REPO_URL } else { "https://gitee.com/aptes-906/sentinel.git" }
if (-not (Test-Path (Join-Path $SourceDir "sentinel-x\pom.xml"))) {
    Write-Info "源码目录无效（$SourceDir），尝试克隆源码仓库..."
    if ((Test-Path "..\projects") -and -not (Test-Path "..\projects\sentinel-x\pom.xml")) {
        Die "..\projects 已存在但不是有效的源码仓库，请清理或手动指定源码路径"
    }
    git clone --depth 1 $sourceRepoUrl "..\projects"
    if ($LASTEXITCODE -ne 0) { Die "源码克隆失败，请手动执行: git clone $sourceRepoUrl ..\projects" }
    Set-EnvVar -Key "SOURCE_DIR" -Value "../projects"
    $SourceDir = "..\projects"
} else {
    git -C $SourceDir pull --ff-only 2>$null
    if ($LASTEXITCODE -ne 0) { Write-Warn2 "源码更新失败（本地有改动或网络问题），使用现有代码继续" }
}
$sourceCommit = git -C $SourceDir rev-parse HEAD 2>$null
if (-not $sourceCommit) { $sourceCommit = "unknown" }
$commitShort = $sourceCommit.Substring(0, [Math]::Min(12, $sourceCommit.Length))
Write-Info "源码就绪: $SourceDir @ $commitShort"

# =============================================================
# 5/9 构建镜像（升级前自动备份旧镜像标签）
# =============================================================
Write-Step "5/9 构建镜像"
$rollbackTag = "rollback-$Ts"
$rebuilt = $false
foreach ($svc in @("backend", "engine", "ai-platform", "frontend")) {
    docker image inspect "sentinel-x/${svc}:4.0" 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
        docker tag "sentinel-x/${svc}:4.0" "sentinel-x/${svc}:$rollbackTag"
        $rebuilt = $true
    }
}
if ($rebuilt) { Write-Info "已备份当前镜像标签: sentinel-x/*:$rollbackTag（回滚时使用）" }
else { Write-Info "首次部署，无旧镜像需要备份" }
$sourceDirNorm = $SourceDir -replace "\\", "/"
@"
ROLLBACK_IMAGE_TAG=$rollbackTag
DEPLOY_TIME=$Ts
SOURCE_COMMIT=$sourceCommit
SOURCE_DIR=$sourceDirNorm
"@ | Set-Content -Path "backups\last-deploy.env" -Encoding ASCII

Write-Info "开始构建镜像（首次构建需下载依赖，可能耗时 5-15 分钟）..."
Compose build
if ($LASTEXITCODE -ne 0) { Die "镜像构建失败" }

# =============================================================
# 6/9 初始化数据库
# =============================================================
Write-Step "6/9 初始化数据库"
$mysqlRunning = $false
$names = docker ps --format "{{.Names}}" 2>$null
foreach ($n in $names) { if ($n -eq "sentinel-mysql") { $mysqlRunning = $true } }
if ($mysqlRunning) {
    # 容器内完成 dump（避免 PowerShell 文本管道损坏二进制流），再 docker cp 取出
    Write-Info "检测到运行中的数据库，升级前备份..."
    docker exec sentinel-mysql sh -c 'exec mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --single-transaction --routines --triggers --databases "$MYSQL_DATABASE" > /tmp/upgrade_dump.sql' 2>$null
    if ($LASTEXITCODE -eq 0) {
        docker cp "sentinel-mysql:/tmp/upgrade_dump.sql" "backups\db\pre_upgrade_$Ts.sql"
        docker exec sentinel-mysql rm -f /tmp/upgrade_dump.sql 2>$null
        $dumpFile = "backups\db\pre_upgrade_$Ts.sql"
        if ((Test-Path $dumpFile) -and (Get-Item $dumpFile).Length -gt 0) {
            Write-Info "数据库已备份 -> $dumpFile"
        } else {
            Write-Warn2 "备份文件为空或失败，请人工确认数据库状态后再继续"
        }
    } else {
        Write-Warn2 "mysqldump 执行失败，请人工确认数据库状态后再继续"
    }
} else {
    Write-Info "全新部署：init.sql 与 90-admin-user.sh 将在 MySQL 首次启动时自动执行"
}

Write-Info "优先启动 MySQL 并等待就绪..."
Compose up -d mysql
$ready = $false
for ($i = 1; $i -le 60; $i++) {
    $st = docker inspect -f "{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}" sentinel-mysql 2>$null
    if ($st -eq "healthy") { $ready = $true; break }
    Start-Sleep -Seconds 5
}
if (-not $ready) { Die "MySQL 启动超时，请排查: docker logs sentinel-mysql" }
Write-Info "MySQL 已就绪"

# =============================================================
# 6.5/9 数据库迁移（幂等：新装只登记，升级补齐 V2..Vn）
# =============================================================
Write-Step "6.5/9 数据库迁移"
$srcRel = "../sentinel"
if (Test-Path -LiteralPath ".env") {
    foreach ($line in Get-Content -LiteralPath ".env") {
        if ($line -match '^\s*SOURCE_DIR\s*=\s*(.+?)\s*$') { $srcRel = ($Matches[1] -replace '\\', '/') }
    }
}
$migPath = Join-Path (Join-Path $PSScriptRoot $srcRel) "scripts/apply-migrations.ps1"
if (Test-Path -LiteralPath $migPath) {
    # 子进程调用：迁移脚本内部的 exit 不会提前终止部署
    & powershell -NoProfile -ExecutionPolicy Bypass -File $migPath
    if ($LASTEXITCODE -ne 0) { Die "数据库迁移失败，请检查上方输出（升级前已自动备份到 backups\db\）" }
    Write-Info "数据库迁移完成"
} else {
    Write-Warn2 "未找到迁移脚本：$migPath（跳过；新装通常可用，但升级路径未执行）"
}

# =============================================================
# 7/9 启动服务
# =============================================================
Write-Step "7/9 启动服务"
New-Item -ItemType Directory -Force -Path "certs" | Out-Null
Write-Info "启动全部服务（certs/ 缺少证书时 frontend 容器会自动生成自签名证书）..."
Compose up -d
if ($LASTEXITCODE -ne 0) { Die "服务启动失败" }

# =============================================================
# 8/9 健康检查
# =============================================================
Write-Step "8/9 健康检查"
function Wait-Service {
    param([string]$Name, [string]$Mode = "health")
    Write-Info "等待 $Name 就绪 ..."
    for ($i = 1; $i -le 120; $i++) {
        $st = docker inspect -f "{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}" $Name 2>$null
        if ($st -eq "healthy" -or ($Mode -eq "running" -and $st -eq "running")) { Write-Info "$Name 已就绪（$st）"; return }
        Write-Host -NoNewline "."
        Start-Sleep -Seconds 5
    }
    Die "$Name 超时未就绪，请排查: docker logs $Name"
}

Wait-Service -Name "sentinel-mysql"
Wait-Service -Name "sentinel-redis"
Wait-Service -Name "sentinel-rabbitmq"
Wait-Service -Name "sentinel-backend"
Wait-Service -Name "sentinel-ai" -Mode "running"
Wait-Service -Name "sentinel-engine" -Mode "running"
Wait-Service -Name "sentinel-frontend" -Mode "running"

# =============================================================
# 9/9 输出访问地址
# =============================================================
Write-Step "9/9 部署结果"
$adminLine2 = Select-String -Path ".env" -Pattern "^ADMIN_PASSWORD=(.+)$" | Select-Object -First 1
$adminPassOut = if ($adminLine2) { $adminLine2.Matches[0].Groups[1].Value } else { "未找到（请检查 .env）" }
Write-Host @"

============================================================
  Sentinel-X V4.0 部署完成
============================================================
  访问地址      : https://localhost  （自签名证书，浏览器会提示风险，点击继续即可）
  管理员账号    : admin
  初始密码      : $adminPassOut
                  （仅首次登录使用，系统会强制要求修改密码，请登录后立即更改）
  后端指标接口  : http://127.0.0.1:8080/actuator/prometheus （供 Prometheus 抓取）

  常用命令：
    健康检查  : docker compose ps
    回滚      : bash ./rollback.sh（Git Bash）
    监控      : docker compose -f docker-compose.yml -f docker-compose.monitoring.yml up -d prometheus grafana
    日志      : docker compose logs -f backend

  提示：
  - .env 内含自动生成的数据库/Redis/MQ 密码与 JWT Secret，请勿提交 Git
  - 生产环境请将 certs/ 下的自签名证书替换为 CA 签发证书后重启 frontend
  - 本次部署快照: backups\last-deploy.env（镜像回滚标签 $rollbackTag）
============================================================
"@
