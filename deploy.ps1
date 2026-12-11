# =============================================================
# AIAS 8.0 一键部署脚本（Windows / PowerShell 5.1+）
#
# 流程：环境检测 -> Docker 检测 -> 创建环境变量 -> 拉取源码
#       -> 构建镜像 -> 初始化数据库 -> 启动服务 -> 健康检查 -> 输出访问地址
# 用法：.\deploy.ps1 [-SourceDir <源码仓库路径>] [-MigrateLegacyDb]
# 依赖：Docker Desktop（含 Compose v2）、Git for Windows
# =============================================================
[CmdletBinding()]
param(
    [string]$SourceDir = "",
    # 旧部署（库名 sentinel_x / 用户 sentinel）保留数据时，用它做一次自动迁移
    [switch]$MigrateLegacyDb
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

# -------------------------------------------------------------
# 端口预检：80 / 443 / 3307 / 18082
# 已有栈在跑（升级场景）时跳过，否则会误报自己占用。
# -------------------------------------------------------------
$stackRunning = @(docker ps --filter "label=com.docker.compose.project=aias" --format "{{.Names}}" 2>$null).Count -gt 0
if ($stackRunning) {
    Write-Info "检测到 AIAS 栈已在运行：按升级模式继续，跳过端口预检"
} else {
    $portMap = [ordered]@{
        80    = "前端 HTTP（.env 的 FRONTEND_PORT 或 compose 里 frontend 的 80:80）"
        443   = "前端 HTTPS"
        3307  = "MySQL 映射端口（compose 里 mysql 的 127.0.0.1:3307:3306）"
        18082 = "后端直连端口（compose 里 backend 的 127.0.0.1:18082:8080）"
    }
    $busy = @()
    foreach ($p in $portMap.Keys) {
        $conn = Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue
        if ($conn) {
            $ownerPid = ($conn | Select-Object -First 1 -ExpandProperty OwningProcess)
            $procName = try { (Get-Process -Id $ownerPid -ErrorAction Stop).ProcessName } catch { "unknown" }
            $busy += "$p（被 $procName / PID $ownerPid 占用）"
        }
    }
    if ($busy.Count -gt 0) {
        Write-Warn2 "以下端口已被占用："
        $busy | ForEach-Object { Write-Warn2 "  - $_" }
        Write-Warn2 "处理方式（任选其一）："
        Write-Warn2 "  1) 停掉占用进程：Stop-Process -Id <PID>"
        Write-Warn2 "  2) 改端口映射：编辑 docker-compose.yml 里对应服务的 ports，再重跑本脚本"
        Die "端口冲突，已中止（未做任何改动）"
    }
    Write-Info "端口检查通过（80 / 443 / 3307 / 18082 均空闲）"
}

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

# 探测源码目录：优先相邻 AIAS，其次 projects/AIAS
if (-not $SourceDir) {
    if (Test-Path "..\AIAS\backend") { $SourceDir = "..\AIAS" }
    elseif (Test-Path "..\projects\AIAS\backend") { $SourceDir = "..\projects\AIAS" }
    elseif (Test-Path ".\AIAS\backend") { $SourceDir = ".\AIAS" }
    else { $SourceDir = "..\AIAS" }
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

# -------------------------------------------------------------
# B9：旧命名（库名 sentinel_x / 应用用户 sentinel）迁移到 aias
# 直接改 .env 会让 backend 连到一个空库、把老数据“隔离”在旧库里，
# 所以这里必须先判断库里有没有数据，再决定是自动迁移还是停下来说明。
# -------------------------------------------------------------
$legacyDb = $false
$legacyUser = $false
$dbLine = Select-String -Path ".env" -Pattern "^MYSQL_DATABASE=(.+)$" | Select-Object -First 1
$userLine = Select-String -Path ".env" -Pattern "^MYSQL_USER=(.+)$" | Select-Object -First 1
if ($dbLine -and $dbLine.Matches[0].Groups[1].Value.Trim() -eq "sentinel_x") { $legacyDb = $true }
if ($userLine -and $userLine.Matches[0].Groups[1].Value.Trim() -eq "sentinel") { $legacyUser = $true }

if ($legacyDb -or $legacyUser) {
    Write-Warn2 "检测到旧命名：MYSQL_DATABASE=sentinel_x / MYSQL_USER=sentinel（8.0 起统一为 aias）"
    $hasVolume = @(docker volume ls --format "{{.Name}}" | Where-Object { $_ -like "*mysql_data" }).Count -gt 0
    if ($hasVolume -and -not $MigrateLegacyDb) {
        Die @"
  已存在 MySQL 数据卷，直接改库名会让 backend 连到空库（老数据留在 sentinel_x 里）。
  两种处理方式，任选其一：
    1) 确认不需要老数据：docker compose down -v 后重跑本脚本（会清库）
    2) 保留数据：先备份再自动迁移
         .\deploy.ps1 -MigrateLegacyDb
"@
    }
    if ($MigrateLegacyDb -and $hasVolume) {
        Write-Info "开始迁移旧库 sentinel_x -> aias（导出 → 建库 → 导入 → 校验）..."
        $rootLineTmp = Select-String -Path ".env" -Pattern "^MYSQL_ROOT_PASSWORD=(.+)$" | Select-Object -First 1
        $rootPw = if ($rootLineTmp) { $rootLineTmp.Matches[0].Groups[1].Value } else { "" }
        $bak = "backups\db\legacy-$Ts.sql"
        New-Item -ItemType Directory -Force -Path "backups\db" | Out-Null

        # 1) 导出：不带 --databases，避免 dump 里出现 CREATE/USE sentinel_x，
        #    否则必须做字符串替换 —— 而 PowerShell 5.1 的 Get-Content/Set-Content
        #    会引入 BOM 与编码损坏（实测中文被破坏、导入直接语法错）。
        docker exec -e "MYSQL_PWD=$rootPw" aias-mysql sh -c "exec mysqldump -uroot --single-transaction --routines --triggers sentinel_x > /tmp/legacy.sql" 2>$null
        if ($LASTEXITCODE -ne 0) { Die "旧库导出失败，已中止（未修改 .env）" }
        docker cp "aias-mysql:/tmp/legacy.sql" $bak | Out-Null
        Write-Info "旧库已备份: $bak"

        # 2) 建目标库（旧环境里 MYSQL_DATABASE=sentinel_x，aias 库可能根本不存在）
        docker exec -e "MYSQL_PWD=$rootPw" aias-mysql mysql -uroot -e "CREATE DATABASE IF NOT EXISTS aias CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;" 2>$null
        if ($LASTEXITCODE -ne 0) { Die "创建 aias 库失败，已中止（未修改 .env）" }

        # 3) 导入：直接连到 aias，表会建在目标库里，不做任何文本替换
        docker exec -e "MYSQL_PWD=$rootPw" aias-mysql sh -c "exec mysql -uroot aias < /tmp/legacy.sql"
        if ($LASTEXITCODE -ne 0) { Die "旧库导入 aias 失败；备份在 $bak，.env 未修改" }

        # 4) 校验：目标库至少要有表，且不是空的
        $tableCount = docker exec -e "MYSQL_PWD=$rootPw" aias-mysql mysql -uroot -N -B -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='aias';" 2>$null
        if (-not $tableCount -or [int]$tableCount -lt 1) {
            Die "迁移后 aias 库里没有任何表；备份在 $bak，.env 未修改"
        }
        Write-Info "数据迁移完成：aias 库现有 $($tableCount.Trim()) 张表"
        docker exec aias-mysql rm -f /tmp/legacy.sql 2>$null
    }
    Set-EnvVar -Key "MYSQL_DATABASE" -Value "aias"
    Set-EnvVar -Key "MYSQL_USER" -Value "aias"
    Write-Info "已把 .env 的库名/用户改为 aias"
}

$sourceRepoUrl = if ($env:SENTINEL_SOURCE_REPO_URL) { $env:SENTINEL_SOURCE_REPO_URL } else { "https://gitee.com/aptes-906/AIAS.git" }
if (-not (Test-Path (Join-Path $SourceDir "backend\pom.xml"))) {
    Write-Info "源码目录无效（$SourceDir），尝试克隆源码仓库..."
    if ((Test-Path "..\AIAS") -and -not (Test-Path "..\AIAS\backend\pom.xml")) {
        Die "..\AIAS 已存在但不是有效的源码仓库，请清理或手动指定源码路径"
    }
    git clone --depth 1 $sourceRepoUrl "..\AIAS"
    if ($LASTEXITCODE -ne 0) { Die "源码克隆失败，请手动执行: git clone $sourceRepoUrl ..\AIAS" }
    Set-EnvVar -Key "SOURCE_DIR" -Value "../AIAS"
    $SourceDir = "..\AIAS"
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
# 注意：不要用 `docker image inspect ... 2>$null` —— 镜像不存在时 docker 往 stderr 写，
# PowerShell 5.1 在 $ErrorActionPreference=Stop 下会把它当成异常直接终止脚本
# （首次部署必踩）。改成先列出现有 tag 再判断，全程不产生 stderr。
$existingTags = @(docker images --format "{{.Repository}}:{{.Tag}}" 2>$null)
foreach ($svc in @("backend", "engine", "ai-platform", "frontend")) {
    if ($existingTags -contains "aias/${svc}:8.0") {
        docker tag "aias/${svc}:8.0" "aias/${svc}:$rollbackTag" | Out-Null
        $rebuilt = $true
    }
}
if ($rebuilt) { Write-Info "已备份当前镜像标签: aias/*:$rollbackTag（回滚时使用）" }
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
foreach ($n in $names) { if ($n -eq "aias-mysql") { $mysqlRunning = $true } }
if ($mysqlRunning) {
    # 容器内完成 dump（避免 PowerShell 文本管道损坏二进制流），再 docker cp 取出
    Write-Info "检测到运行中的数据库，升级前备份..."
    $dumpPassword = ""
    $dumpRootLine = Select-String -Path ".env" -Pattern "^MYSQL_ROOT_PASSWORD=(.+)$" | Select-Object -First 1
    if ($dumpRootLine) { $dumpPassword = $dumpRootLine.Matches[0].Groups[1].Value }
    # 密码走 MYSQL_PWD：命令行 -p 会让 mysqldump 打 warning，而本脚本 ErrorActionPreference=Stop
    # 会把它当成终止错误，导致"第二次 deploy"在备份步骤直接退出（A0-5 复现）。
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    docker exec -e "MYSQL_PWD=$dumpPassword" aias-mysql sh -c 'exec mysqldump -uroot --single-transaction --routines --triggers --databases "$MYSQL_DATABASE" > /tmp/upgrade_dump.sql' 2>&1 | Out-Null
    $dumpExit = $LASTEXITCODE
    $ErrorActionPreference = $prevEap
    if ($dumpExit -eq 0) {
        docker cp "aias-mysql:/tmp/upgrade_dump.sql" "backups\db\pre_upgrade_$Ts.sql"
        docker exec aias-mysql rm -f /tmp/upgrade_dump.sql 2>$null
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
    Write-Info "全新部署：库结构由 backend Flyway 在启动时全量创建（V1..V23），admin 由 AdminAccountInitializer 自举"
}

Write-Info "优先启动 MySQL 并等待就绪..."
Compose up -d mysql
$ready = $false
for ($i = 1; $i -le 60; $i++) {
    $st = docker inspect -f "{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}" aias-mysql 2>$null
    if ($st -eq "healthy") { $ready = $true; break }
    Start-Sleep -Seconds 5
}
if (-not $ready) { Die "MySQL 启动超时，请排查: docker logs aias-mysql" }
Write-Info "MySQL 已就绪"

# -------------------------------------------------------------
# 部署前探测：数据库里是否已经有 admin
# 决定第 9 步该打印哪个密码 —— 已有 admin 时后端不会覆盖它，
# 此时 .env 里的 ADMIN_PASSWORD 是旧值，打印出来会误导用户。
# -------------------------------------------------------------
function Read-EnvValue {
    param([string]$Key, [string]$Default = "")
    $line = Select-String -Path ".env" -Pattern "^$Key=(.*)$" | Select-Object -First 1
    if ($line) { return $line.Matches[0].Groups[1].Value.Trim() }
    return $Default
}
$mysqlRootPassword = Read-EnvValue "MYSQL_ROOT_PASSWORD"
$dbName = Read-EnvValue "MYSQL_DATABASE" "aias"
$adminExistedBefore = $false
if ($mysqlRootPassword) {
    # 全新部署时 user_account 表还不存在，直接查询会报 1146；
    # 而 PowerShell 5.1 在 EAP=Stop 下会把 docker 的 stderr 当成致命异常。
    # 所以：先查 information_schema 判断表在不在，全程把 EAP 降到 Continue。
    $eapPrev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $tableExists = docker exec -e "MYSQL_PWD=$mysqlRootPassword" aias-mysql `
            mysql -uroot -N -B -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$dbName' AND table_name='user_account';" 2>$null
        if ($tableExists -and $tableExists.Trim() -eq "1") {
            $countOut = docker exec -e "MYSQL_PWD=$mysqlRootPassword" aias-mysql `
                mysql -uroot -N -B -e "SELECT COUNT(*) FROM ``$dbName``.user_account WHERE username='admin';" 2>$null
            if ($countOut -and $countOut.Trim() -eq "1") {
                $adminExistedBefore = $true
                Write-Warn2 "检测到数据库里已有 admin 账号：本次不会覆盖其密码（升级 / 复用数据卷）"
            } else {
                Write-Info "库里没有 admin：本次由 backend 自举创建"
            }
        } else {
            Write-Info "空库（user_account 尚未创建）：admin 由 backend 启动时自举"
        }
    } finally {
        $ErrorActionPreference = $eapPrev
    }
}

# =============================================================
# 6.5/9 数据库迁移（幂等：新装只登记，升级补齐 V2..Vn）
# =============================================================
Write-Step "6.5/9 数据库迁移（由 backend Flyway 接管）"
Write-Info "schema 唯一来源：backend/src/main/resources/db/migration（V1..V23）"
Write-Info "空 volume：backend 启动时全量建表并自举 admin；升级：Flyway 自动补齐未应用版本"
Write-Info "旧的 scripts/apply-migrations.ps1 + migration/V*.sql 双迁移路径已删除（P0-1）"

# =============================================================
# 7/9 启动服务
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

Wait-Service -Name "aias-mysql"
Wait-Service -Name "aias-redis"
Wait-Service -Name "aias-rabbitmq"
Wait-Service -Name "aias-backend"
Wait-Service -Name "aias-ai" -Mode "running"
Wait-Service -Name "aias-engine" -Mode "running"
Wait-Service -Name "aias-engine-tools"
Wait-Service -Name "aias-frontend" -Mode "running"

# =============================================================
# 8.5/9 应用账号（aias）幂等补建（B0-2 / N-45②）
# =============================================================
# MySQL 只在**空 datadir** 上按 MYSQL_USER 建用户：老卷起新库不补建，backend 报 1045。
# 这里在 `up -d` 且 healthy 之后跑一次 AIAS 仓里的公共脚本；脚本自身幂等
# （已存在会打印 `ensure_app_user: already ok`），失败必须非零退出、不许静默。
Write-Step "8.5/9 应用账号（aias）自检"
$mysqlRootPassword = ""
$rootLine = Select-String -Path ".env" -Pattern "^MYSQL_ROOT_PASSWORD=(.+)$" | Select-Object -First 1
if ($rootLine) { $mysqlRootPassword = $rootLine.Matches[0].Groups[1].Value }
if (-not $mysqlRootPassword) {
    Die "无法从 .env 读取 MYSQL_ROOT_PASSWORD，不能执行 ensure_app_user.ps1"
}
$ensureAppUser = Join-Path $SourceDir "scripts\migrate\ensure_app_user.ps1"
if (-not (Test-Path -LiteralPath $ensureAppUser)) {
    Die "找不到应用账号脚本: $ensureAppUser（源码目录 $SourceDir 下缺少 scripts/migrate/ensure_app_user.ps1）"
}
Write-Info "调用 $ensureAppUser"
& powershell -NoProfile -ExecutionPolicy Bypass -File $ensureAppUser `
    -Host 127.0.0.1 -Port 3307 -User root -Password $mysqlRootPassword
if ($LASTEXITCODE -ne 0) {
    Die "ensure_app_user 失败（exit=$LASTEXITCODE）：aias 用户未就绪，backend 会报 1045"
}
Write-Info "应用账号就绪（ensure_app_user exit=0）"

# =============================================================
# 9/9 输出访问地址
# =============================================================
Write-Step "9/9 部署结果"
$adminLine2 = Select-String -Path ".env" -Pattern "^ADMIN_PASSWORD=(.+)$" | Select-Object -First 1
$adminPassOut = if ($adminLine2) { $adminLine2.Matches[0].Groups[1].Value } else { "" }
# 老部署（quickstart.sh 早期版本）会留下 Sentinel@xxxxxx 这种弱口令，.env 复用时会原样带过来
if ($adminPassOut -and ($adminPassOut -match '^Sentinel@' -or $adminPassOut.Length -lt 12)) {
    Write-Warn2 "当前 ADMIN_PASSWORD 看起来是旧版弱口令（长度 $($adminPassOut.Length)）；建议登录后立即改密，或先运行 .\reset-admin-password.ps1"
}
$localIp = (Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.IPAddress -notmatch '^(127\.|169\.254\.)' -and $_.PrefixOrigin -ne 'WellKnown' } |
    Select-Object -First 1 -ExpandProperty IPAddress)

if ($adminExistedBefore) {
    # 老库：后端不会覆盖既有密码，.env 里的值不可信，必须明确告诉用户去哪找
    $credBlock = @"

  管理员账号    : admin
  密码          : 沿用数据库中已有的密码（本次部署**没有**修改它）
                  .env 里的 ADMIN_PASSWORD 是历史值，可能已失效 —— 不要直接照抄
  忘记密码      : cd $PSScriptRoot
                  .\reset-admin-password.ps1
"@
    $desktopNote = "本次为升级/复用数据卷部署，管理员密码以数据库为准，未写入凭据文件。"
    $desktopPass = "（见 .env 历史值，可能已失效；忘记请运行 reset-admin-password.ps1）"
} else {
    $credBlock = @"

  管理员账号    : admin
  初始密码      : $adminPassOut
                  （首次登录会强制修改密码，请登录后立即更改）
"@
    $desktopNote = "首次部署生成的管理员密码，首次登录会强制修改。"
    $desktopPass = $adminPassOut
}

# 把凭据写到桌面，方便用户之后再看（终端滚走了也不怕）
$desktopDir = [Environment]::GetFolderPath("Desktop")
if (-not $desktopDir -or -not (Test-Path $desktopDir)) { $desktopDir = $PSScriptRoot }
$credFile = Join-Path $desktopDir "AIAS-管理员凭据.txt"
$credText = @"
AIAS 8.0 部署凭据
生成时间 : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
访问地址 : http://127.0.0.1/          （本机）
           http://$localIp/     （同内网其它机器，如可用）
           https://127.0.0.1/         （自签名证书，浏览器提示风险点"继续"）
管理员   : admin
密码     : $desktopPass

$desktopNote

首次登录会强制修改密码。多人使用时：admin 登录后到「设置 → 访问」新建用户并分配角色。
忘记密码：cd "$PSScriptRoot"; .\reset-admin-password.ps1
本文件包含明文密码，看完请删除或妥善保存，不要提交到 Git。
"@
try {
    [IO.File]::WriteAllText($credFile, $credText, (New-Object Text.UTF8Encoding($false)))
    $credSaved = $credFile
} catch {
    $credSaved = "写入失败：$($_.Exception.Message)"
}

Write-Host @"

============================================================
  AIAS 8.0 部署完成
============================================================
  访问地址      : http://127.0.0.1/          （本机）
                  http://$localIp/     （同内网其它机器）
                  https://127.0.0.1/         （自签名证书，点"继续"即可）
$credBlock
  凭据已保存    : $credSaved
  后端指标接口  : http://127.0.0.1:18082/actuator/prometheus

  常用命令：
    健康检查  : docker compose ps
    回滚      : bash ./rollback.sh（Git Bash）
    监控      : docker compose -f docker-compose.yml -f docker-compose.monitoring.yml up -d prometheus grafana
    日志      : docker compose logs -f backend

  提示：
  - .env 内含自动生成的数据库/Redis/MQ 密码与 JWT Secret，请勿提交 Git
  - 生产环境请将 certs/ 下的自签名证书替换为 CA 签发证书后重启 frontend
  - 本次部署快照: backups\last-deploy.env（镜像回滚标签 $rollbackTag）
  - 想看密码：.\show-admin-password.ps1
============================================================
"@

