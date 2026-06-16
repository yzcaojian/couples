# 以管理员身份运行此脚本，允许局域网访问后端 8000 端口
# 右键 PowerShell → 以管理员身份运行 →:
#   Set-ExecutionPolicy -Scope Process Bypass
#   & "d:\ai-created\couples\scripts\open-firewall-8000.ps1"

$ruleName = "Couples API 8000"
$existing = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
if ($existing) {
    Write-Host "规则已存在: $ruleName"
} else {
    New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Protocol TCP -LocalPort 8000 -Action Allow
    Write-Host "已添加防火墙入站规则: TCP 8000"
}

Write-Host ""
Write-Host "请在手机浏览器测试: http://192.168.0.106:8000/docs"
