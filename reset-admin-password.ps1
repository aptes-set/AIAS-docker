# 重置 admin 密码（离线可用，不依赖 bcrypt/pip/网络）
# 用法:
#   .\reset-admin-password.ps1                 # 随机 18 位
#   .\reset-admin-password.ps1 -Password 'Xxx' # 指定密码
#   .\reset-admin-password.ps1 -NoRestart      # 只改库，不重建 backend
# 原理: 把库里 admin 密码写成 "$sentinel-plain$<明文>" 占位，并同步 .env 的
#       ADMIN_PASSWORD，随后 --force-recreate backend，启动时 AdminPasswordInitializer
#       自动 BCrypt 重哈希（must_change_password=1，首次登录强制改密）。

param(
    [string]$Password,
    [switch]$NoRestart
)

$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $MyInvocation.MyCommand.Path)
try {
    if (-not (Test-Path '.env')) { throw '.env 不存在，请在 sentinel-docker 目录执行' }

    if (-not $Password) {
        $chars = ([char[]](48..57 + 65..90 + 97..122))
        $Password = -join (1..18 | ForEach-Object { $chars | Get-Random })
    }

    # 同步 .env（不写明文哈希；占位模式由 backend 重哈希）
    $lines = Get-Content '.env' -Encoding UTF8
    function Set-Line([string[]]$arr, [string]$key, [string]$value) {
        $hit = $false
        $out = foreach ($l in $arr) {
            if ($l -match "^$([regex]::Escape($key))=") { $hit = $true; "$key=$value" } else { $l }
        }
        if (-not $hit) { $out += "$key=$value" }
        return $out
    }
    $lines = Set-Line $lines 'ADMIN_PASSWORD' $Password
    $lines = Set-Line $lines 'ADMIN_PASSWORD_HASH' ''
    [IO.File]::WriteAllLines((Resolve-Path '.env'), $lines, (New-Object Text.UTF8Encoding($false)))

    $mp = ($lines | Where-Object { $_ -match '^MYSQL_ROOT_PASSWORD=' } | Select-Object -First 1) -replace '^MYSQL_ROOT_PASSWORD=', ''
    $db = ($lines | Where-Object { $_ -match '^MYSQL_DATABASE=' } | Select-Object -First 1) -replace '^MYSQL_DATABASE=', ''
    if (-not $db) { $db = 'sentinel_x' }

    $marker = '$sentinel-plain$'
    $sql = "SET NAMES utf8mb4; UPDATE ``$db``.user_account SET password='$marker$Password', must_change_password=1 WHERE username='admin'; SELECT ROW_COUNT() AS updated;"
    $tmp = Join-Path $env:TEMP 'sentinel_reset_admin.sql'
    [IO.File]::WriteAllText($tmp, $sql, (New-Object Text.UTF8Encoding($false)))

    docker cp $tmp sentinel-mysql:/tmp/reset_admin.sql | Out-Null
    docker exec -e MYSQL_PWD=$mp sentinel-mysql sh -c "mysql --default-character-set=utf8mb4 -uroot -N < /tmp/reset_admin.sql"
    if ($LASTEXITCODE -ne 0) { throw '密码写入失败（检查 MySQL 是否运行）' }
    docker exec sentinel-mysql rm -f /tmp/reset_admin.sql | Out-Null
    Remove-Item $tmp -Force

    Write-Host "[OK] admin 密码已写入占位值（必须首次登录改密）" -ForegroundColor Green
    Write-Host "     账号: admin" -ForegroundColor Cyan
    Write-Host "     密码: $Password" -ForegroundColor Yellow

    if (-not $NoRestart) {
        Write-Host '[..] 重建 backend 以触发 BCrypt 重哈希 ...'
        docker compose -f docker-compose.yml up -d --no-deps --force-recreate backend
        for ($i = 1; $i -le 60; $i++) {
            $st = docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' sentinel-backend 2>$null
            if ($st -eq 'healthy') { Write-Host "[OK] backend healthy" -ForegroundColor Green; break }
            Start-Sleep -Seconds 3
        }
    }
    Write-Host '完成。若仍无法登录，检查 backend 日志: docker logs sentinel-backend | Select-String AdminPassword'
}
finally {
    Pop-Location
}
