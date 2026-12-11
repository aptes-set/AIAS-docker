# AIAS 7.0 一键部署（Windows PowerShell）
# 用法：
#   powershell -ExecutionPolicy Bypass -File scripts/bootstrap.ps1
#   powershell -ExecutionPolicy Bypass -File scripts/bootstrap.ps1 -SkipStart
#
# 设计：幂等。已有 .env 不覆盖；已有数据卷不删除；外部网络缺失时创建。

param(
    [switch]$SkipStart
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$EnvFile = Join-Path $Root '.env'
$Example = Join-Path $Root '.env.example'

function Write-Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg) { Write-Host "[OK] $msg" -ForegroundColor Green }
function Write-Bad($msg) { Write-Host "[FAIL] $msg" -ForegroundColor Red }

function New-HexSecret([int]$bytes = 32) {
    $buf = New-Object byte[] $bytes
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($buf)
    $rng.Dispose()
    return (($buf | ForEach-Object { $_.ToString('x2') }) -join '')
}

function Set-EnvValue([string]$path, [string]$key, [string]$value) {
    $lines = Get-Content $path -Encoding UTF8
    $pattern = "^$([regex]::Escape($key))="
    $hit = $false
    $out = foreach ($line in $lines) {
        if ($line -match $pattern) { $hit = $true; "$key=$value" } else { $line }
    }
    if (-not $hit) { $out = @($out) + "$key=$value" }
    [IO.File]::WriteAllLines($path, $out, (New-Object Text.UTF8Encoding($false)))
}

function Wait-Healthy([string]$name, [int]$timeoutSec = 180) {
    $deadline = (Get-Date).AddSeconds($timeoutSec)
    while ((Get-Date) -lt $deadline) {
        $st = docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' $name 2>$null
        if ($st -eq 'healthy' -or $st -eq 'running') { return $true }
        Start-Sleep -Seconds 3
    }
    return $false
}

Write-Step '检查 Docker'
docker info 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Bad 'Docker Engine 不可用'; exit 1 }
Write-Ok 'Docker ready'

Write-Step '准备 .env'
if (-not (Test-Path $EnvFile)) {
    if (-not (Test-Path $Example)) { Write-Bad '.env.example 不存在'; exit 1 }
    Copy-Item $Example $EnvFile
    Set-EnvValue $EnvFile 'MYSQL_ROOT_PASSWORD' (New-HexSecret 24)
    Set-EnvValue $EnvFile 'MYSQL_PASSWORD' (New-HexSecret 24)
    Set-EnvValue $EnvFile 'REDIS_PASSWORD' (New-HexSecret 24)
    Set-EnvValue $EnvFile 'RABBITMQ_DEFAULT_PASS' (New-HexSecret 24)
    Set-EnvValue $EnvFile 'JWT_SECRET' (New-HexSecret 48)
    Set-EnvValue $EnvFile 'INTERNAL_API_TOKEN' (New-HexSecret 24)
    Set-EnvValue $EnvFile 'AI_CONFIG_ENCRYPT_KEY' (New-HexSecret 32)
    $admin = New-HexSecret 16
    Set-EnvValue $EnvFile 'ADMIN_PASSWORD' $admin
    Set-Content (Join-Path $Root 'admin_initial_password.txt') $admin -Encoding ASCII
    Write-Ok '已生成 .env 和 admin_initial_password.txt'
} else {
    Write-Ok '使用已有 .env（不覆盖密钥）'
}

# 读取数据库参数，供 smoke 使用
$envLines = Get-Content $EnvFile -Encoding UTF8
function EnvVal([string]$k) {
    $line = $envLines | Where-Object { $_ -match "^$([regex]::Escape($k))=" } | Select-Object -First 1
    if (-not $line) { return '' }
    return ($line.Split('=', 2)[1]).Trim().Trim("'")
}
$rootPw = EnvVal 'MYSQL_ROOT_PASSWORD'
$dbName = EnvVal 'MYSQL_DATABASE'
if (-not $rootPw -or -not $dbName) { Write-Bad '.env 缺少 MYSQL_ROOT_PASSWORD/MYSQL_DATABASE'; exit 1 }

Write-Step '创建外部网络'
foreach ($net in @('sentinel-net', 'sx-sandbox-net', 'sx-egress-net')) {
    docker network inspect $net *> $null
    if ($LASTEXITCODE -ne 0) {
        docker network create $net | Out-Null
        Write-Ok "created network $net"
    } else {
        Write-Ok "network $net exists"
    }
}

Write-Step '检查镜像'
foreach ($img in @('aias/backend:8.0', 'aias/ai-platform:8.0', 'aias/engine:8.0', 'aias/sandbox-runner:8.0', 'aias/frontend:8.0')) {
    docker image inspect $img *> $null
    if ($LASTEXITCODE -ne 0) { Write-Bad "缺少镜像 $img，请先构建/加载"; exit 1 }
}
Write-Ok 'AIAS 镜像齐全'

if ($SkipStart) { Write-Ok 'SkipStart：只做检查'; exit 0 }

Write-Step '启动 AIAS 栈'
Push-Location $Root
try {
    docker compose -p aias -f docker-compose.yml up -d
    if ($LASTEXITCODE -ne 0) { Write-Bad 'docker compose up 失败'; exit 1 }
} finally {
    Pop-Location
}

Write-Step '等待健康'
$required = @('aias-mysql', 'aias-redis', 'aias-rabbitmq', 'aias-backend', 'aias-ai', 'aias-sandbox', 'aias-engine-tools')
foreach ($c in $required) {
    if (-not (Wait-Healthy $c 240)) { Write-Bad "$c 未 healthy"; exit 1 }
    Write-Ok "$c healthy"
}
Start-Sleep -Seconds 3

Write-Step '数据库检查（Flyway + admin 自举）'
$sql = @(
  "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$dbName';",
  "SELECT COUNT(*) FROM $dbName.task;",
  "SELECT COUNT(*) FROM $dbName.flyway_schema_history WHERE success=1;",
  "SELECT COUNT(*) FROM $dbName.user_account WHERE username='admin' AND status=1 AND deleted=0;"
) -join ' '
$tmp = Join-Path $env:TEMP 'aias_bootstrap_db.sql'
[IO.File]::WriteAllText($tmp, $sql, (New-Object Text.UTF8Encoding($false)))
docker cp $tmp aias-mysql:/tmp/bootstrap_db.sql | Out-Null
$rows = docker exec -e MYSQL_PWD=$rootPw aias-mysql sh -c 'mysql -uroot -N < /tmp/bootstrap_db.sql' 2>$null
$rows = @($rows | Where-Object { $_ -ne '' })
$tables = [int]($rows[0]); $flyway = [int]($rows[2]); $admin = [int]($rows[3])
if ($tables -lt 20) { Write-Bad "表数不足: $tables（Flyway 未跑完？）"; exit 1 }
if ($flyway -lt 7) { Write-Bad "flyway_schema_history 记录不足: $flyway"; exit 1 }
if ($admin -ne 1) { Write-Bad 'admin 自举失败（AdminAccountInitializer 未生效）'; exit 1 }
Write-Ok "DB $dbName tables=$tables flyway=$flyway admin=$admin"

Write-Step 'HTTP smoke'
$https = curl.exe -k -s -o NUL -w '%{http_code}' --max-time 15 https://localhost/
$backend = curl.exe -s -o NUL -w '%{http_code}' --max-time 15 http://localhost:18082/actuator/health
if ($https -ne '200') { Write-Bad "frontend https=$https"; exit 1 }
if ($backend -ne '200') { Write-Bad "backend health=$backend"; exit 1 }
Write-Ok "frontend=$https backend=$backend"

Write-Host ''
Write-Host 'AIAS 7.0 启动完成。' -ForegroundColor Green
Write-Host "控制台: https://localhost/"
Write-Host "管理员密码: $(Join-Path $Root 'admin_initial_password.txt')"
Write-Host "backend: http://localhost:18082/actuator/health"

exit 0
