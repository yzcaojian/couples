@echo off
:: 双击运行，UAC 点「是」即可放行 8000 端口
netsh advfirewall firewall add rule name="Couples API 8000" dir=in action=allow protocol=TCP localport=8000
if %errorlevel%==0 (
    echo.
    echo [OK] 防火墙已放行 8000 端口
    echo 请在手机浏览器打开: http://192.168.0.106:8000/docs
) else (
    echo.
    echo [失败] 请右键本文件 - 以管理员身份运行
)
echo.
pause
