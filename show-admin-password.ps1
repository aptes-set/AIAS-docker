#Requires -Version 5.1
<#
.SYNOPSIS
    显示当前部署的管理员账号与初始密码（从 .env 读取），并提示凭据文件位置。

.DESCRIPTION
    密码只存在于 AIAS-docker\.env 与本脚本同目录生成的「AIAS-管理员凭据.txt」里。
    如果 .env 里的值是历史值（升级部署后后端不会覆盖既有密码），这里会明确提示。

.EXAMPLE
    .\show-admin-password.ps1
#>
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    if (-not (Test-Path '.env')) {
        Write-Host "[错误] 当前目录没有 .env，说明还没部署过。" -ForegroundColor Red
        Write-Host "       先运行：.\deploy.ps1" -ForegroundColor Yellow
        return
    }

    $line = Select-String -Path '.env' -Pattern '^ADMIN_PASSWORD=(.+)$' | Select-Object -First 1
    $hashLine = Select-String -Path '.env' -Pattern '^ADMIN_PASSWORD_HASH=(.+)$' | Select-Object -First 1
    $pwd = if ($line) { $line.Matches[0].Groups[1].Value.Trim() } else { '' }

    Write-Host ""
    Write-Host "  AIAS 管理员账号" -ForegroundColor Cyan
    Write-Host "  账号 : admin"
    if ($pwd) {
        Write-Host "  密码 : $pwd" -ForegroundColor Yellow
    } elseif ($hashLine) {
        Write-Host "  密码 : 使用 ADMIN_PASSWORD_HASH（BCrypt 摘要），明文不在此处" -ForegroundColor Yellow
        Write-Host "         忘记了就重置：.\reset-admin-password.ps1"
    } else {
        Write-Host "  密码 : .env 里没有 ADMIN_PASSWORD" -ForegroundColor Yellow
        Write-Host "         （可能是只 docker compose up 启动的，密码在 backend 启动日志里）"
        Write-Host "         查看：docker logs aias-backend 2>&1 | Select-String '初始密码'"
        Write-Host "         或重置：.\reset-admin-password.ps1"
    }

    $desktop = [Environment]::GetFolderPath('Desktop')
    $cred = if ($desktop) { Join-Path $desktop 'AIAS-管理员凭据.txt' } else { '' }
    if ($cred -and (Test-Path $cred)) {
        Write-Host ""
        Write-Host "  凭据文件 : $cred" -ForegroundColor DarkGray
    }

    Write-Host ""
    Write-Host "  注意：升级部署时后端不会覆盖数据库里已有的密码，" -ForegroundColor DarkYellow
    Write-Host "        上面显示的值可能已失效；请优先用 reset-admin-password 重设。" -ForegroundColor DarkYellow
    Write-Host ""
}
finally {
    Pop-Location
}
