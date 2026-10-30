# =============================================================
# Sentinel-X 6.0 一键启动（Windows / PowerShell 5.1+）
#
# 用法：
#   .\quickstart.ps1              # 零配置：自动生成 .env、构建并启动
#   .\quickstart.ps1 -NoBuild     # 跳过构建，直接用现有镜像
#   .\quickstart.ps1 -Down        # 停止（保留数据卷）
#   .\quickstart.ps1 -Reset       # 停止并删除数据卷（危险）
#
# 说明：首次运行会在当前目录生成 .env（随机密钥/密码），不会覆盖已有 .env。
#       管理员密码会打印在最后，并写入 .env 的 ADMIN_PASSWORD。
# =============================================================
[CmdletBinding()]
param(
    [switch]$NoBuild,
    [switch]$Down,
    [switch]$Reset
)

$ErrorActionPreference = "Stop"
Set-Location -LiteralPath $PSScriptRoot

function Info($m) { Write-Host "[quickstart] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[quickstart] $m" -ForegroundColor Yellow }
function Die($m) { Write-Host "[quickstart][ERROR] $m" -ForegroundColor Red; exit 1 }

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Die "未找到 docker。请先安装 Docker Desktop：https://www.docker.com/products/docker-desktop/"
}
docker info 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { Die "Docker 未运行，请先启动 Docker Desktop。" }
docker compose version 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { Die "未找到 docker compose v2，请升级 Docker Desktop。" }

if ($Reset) {
    Warn "即将删除所有数据卷（数据库/Redis/MQ/Qdrant），此操作不可恢复。"
    $answer = Read-Host "输入 YES 继续"
    if ($answer -ne "YES") { Die "已取消。" }
    docker compose down -v
    Info "已停止并删除数据卷。"
    exit 0
}
if ($Down) {
    docker compose down
    Info "已停止（数据卷保留）。"
    exit 0
}

function New-Secret([int]$bytes = 32) {
    $buf = New-Object byte[] $bytes
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($buf)
    return [Convert]::ToBase64String($buf)
}
function New-Alnum([int]$len = 16) {
    $chars = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"
    $buf = New-Object byte[] $len
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($buf)
    -join ($buf | ForEach-Object { $chars[$_ % $chars.Length] })
}

# 源码目录：优先 ../sentinel，其次 ../projects/sentinel，最后让用户显式指定
$sourceDir = ""
if (Test-Path (Join-Path $PSScriptRoot "..\sentinel\backend")) {
    $sourceDir = "../sentinel"
} elseif (Test-Path (Join-Path $PSScriptRoot "..\projects\sentinel\backend")) {
    $sourceDir = "../projects/sentinel"
} else {
    Warn "未在相邻目录找到 sentinel 源码仓库，请设置 SOURCE_DIR 环境变量或修改 .env。"
}

$envPath = Join-Path $PSScriptRoot ".env"
$adminPassword = ""
if (Test-Path $envPath) {
    Info "检测到已有 .env，复用其中配置（不覆盖）。"
    $line = Select-String -Path $envPath -Pattern '^ADMIN_PASSWORD=' | Select-Object -First 1
    if ($line) { $adminPassword = ($line.Line -split '=', 2)[1] }
} else {
    Info "未找到 .env，生成随机密钥与密码..."
    $adminPassword = "Sentinel@" + (New-Alnum 12)
    $lines = @(
        "# Sentinel-X 6.0 自动生成（quickstart.ps1）"
        "TZ=Asia/Shanghai"
        "MYSQL_ROOT_PASSWORD=$(New-Secret 24)"
        "MYSQL_DATABASE=sentinel_x"
        "MYSQL_USER=sentinel"
        "MYSQL_PASSWORD=$(New-Secret 24)"
        "REDIS_PASSWORD=$(New-Secret 24)"
        "RABBITMQ_DEFAULT_USER=sentinel"
        "RABBITMQ_DEFAULT_PASS=$(New-Secret 24)"
        "RABBITMQ_DEFAULT_VHOST=/"
        "JWT_SECRET=$(New-Secret 48)"
        "JWT_ACCESS_EXPIRE=1800000"
        "JWT_REFRESH_EXPIRE=604800000"
        "CORS_ALLOWED_ORIGINS=https://localhost,http://localhost,http://localhost:3000"
        "ADMIN_PASSWORD=$adminPassword"
        "AI_CONFIG_ENCRYPT_KEY=$(New-Secret 32)"
        "INTERNAL_API_TOKEN=$(New-Secret 32)"
        "AI_REQUIRE_INTERNAL_TOKEN=1"
        "AI_SERVICE_URL=http://ai-platform:8100"
        "DEEPSEEK_API_KEY="
        "OPENAI_API_KEY="
        "SOURCE_DIR=$sourceDir"
    )
    [System.IO.File]::WriteAllLines($envPath, $lines, (New-Object System.Text.UTF8Encoding($false)))
    Info "已生成 $envPath"
}

if ($NoBuild) {
    Info "跳过构建，直接启动现有镜像..."
    docker compose up -d --remove-orphans
} else {
    Info "构建镜像（首次约 10-30 分钟，取决于网络与磁盘）..."
    docker compose build
    if ($LASTEXITCODE -ne 0) { Die "镜像构建失败，请检查上方日志。" }
    docker compose up -d --remove-orphans
}
if ($LASTEXITCODE -ne 0) { Die "启动失败，请执行：docker compose logs --tail=200" }

Info "等待后端健康检查（最多 4 分钟）..."
$healthy = $false
for ($i = 0; $i -lt 48; $i++) {
    Start-Sleep -Seconds 5
    $status = docker inspect -f '{{.State.Health.Status}}' sentinel-backend 2>$null
    if ($status -eq "healthy") { $healthy = $true; break }
    if (($i % 6) -eq 0) { Info "  ... backend: $status" }
}
if (-not $healthy) {
    Warn "backend 未在预期时间内 healthy，请查看：docker compose logs backend --tail=200"
}

$front = docker inspect -f '{{.State.Status}}' sentinel-frontend 2>$null
Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host " Sentinel-X 已启动" -ForegroundColor Green
Write-Host "   URL:    https://localhost" -ForegroundColor White
Write-Host "   账号:   admin" -ForegroundColor White
if ($adminPassword) { Write-Host "   密码:   $adminPassword" -ForegroundColor Yellow }
Write-Host "   API:    https://localhost/api" -ForegroundColor White
Write-Host "   健康:   https://localhost/api/actuator/health（经 nginx 代理）" -ForegroundColor White
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "常用命令：" -ForegroundColor DarkGray
Write-Host "  docker compose ps" -ForegroundColor DarkGray
Write-Host "  docker compose logs -f backend" -ForegroundColor DarkGray
Write-Host "  .\quickstart.ps1 -Down" -ForegroundColor DarkGray
if ($front -ne "running") {
    Warn "frontend 当前状态：$front（查看 docker compose logs frontend）"
}
