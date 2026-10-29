# 修复既有数据库的字符集/排序规则（乱码、Illegal mix of collations）
# 用法: .\fix-charset.ps1 [-DryRun]
# 说明: init.sql 只在新库执行；已有库需要本脚本把 database/表/列统一成
#       utf8mb4 / utf8mb4_unicode_ci，并输出前后对比。
param([switch]$DryRun)

$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $MyInvocation.MyCommand.Path)
try {
    $lines = Get-Content '.env' -Encoding UTF8
    $mp = ($lines | Where-Object { $_ -match '^MYSQL_ROOT_PASSWORD=' } | Select-Object -First 1) -replace '^MYSQL_ROOT_PASSWORD=', ''
    $db = ($lines | Where-Object { $_ -match '^MYSQL_DATABASE=' } | Select-Object -First 1) -replace '^MYSQL_DATABASE=', ''
    if (-not $db) { $db = 'sentinel_x' }

    $env:MYSQL_PWD = $mp
    $before = docker exec sentinel-mysql mysql -uroot -N -e "SELECT TABLE_NAME, TABLE_COLLATION FROM information_schema.tables WHERE table_schema='$db' AND TABLE_COLLATION <> 'utf8mb4_unicode_ci';"
    if ($before) { Write-Host "待修复表/当前 collation:"; $before | ForEach-Object { "  $_" } }
    else { Write-Host '所有表已是 utf8mb4_unicode_ci'; return }

    if ($DryRun) { Write-Host '[DryRun] 未执行修改'; return }

    # 生成 ALTER 语句（表 + 列统一转换）
    $sql = "SET NAMES utf8mb4; ALTER DATABASE ``$db`` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`n"
    $tables = docker exec sentinel-mysql mysql -uroot -N -e "SELECT TABLE_NAME FROM information_schema.tables WHERE table_schema='$db' AND TABLE_TYPE='BASE TABLE';"
    foreach ($t in $tables) {
        $t = $t.Trim()
        if ($t) { $sql += "ALTER TABLE ``$db``.``$t`` CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`n" }
    }
    $tmp = Join-Path $env:TEMP 'sentinel_fix_charset.sql'
    [IO.File]::WriteAllText($tmp, $sql, (New-Object Text.UTF8Encoding($false)))
    docker cp $tmp sentinel-mysql:/tmp/fix_charset.sql | Out-Null
    docker exec sentinel-mysql sh -c 'mysql --default-character-set=utf8mb4 -uroot < /tmp/fix_charset.sql'
    if ($LASTEXITCODE -ne 0) { throw '字符集修复失败' }
    docker exec sentinel-mysql rm -f /tmp/fix_charset.sql | Out-Null
    Remove-Item $tmp -Force

    $after = docker exec sentinel-mysql mysql -uroot -N -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$db' AND TABLE_COLLATION <> 'utf8mb4_unicode_ci';"
    Write-Host "[OK] 修复完成，剩余异常表: $after" -ForegroundColor Green
}
finally {
    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
    Pop-Location
}
