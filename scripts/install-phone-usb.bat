@echo off
chcp 65001 >nul
echo === Couples 手机 USB 安装（绕过 WiFi 防火墙）===
echo.

set ADB=D:\android-sdk\platform-tools\adb.exe
set APK=d:\ai-created\couples\mobile\build\app\outputs\flutter-apk\app-debug.apk

"%ADB%" devices
echo.
echo 若上面没有 device，请：开启 USB 调试 + 数据线连接 + 手机上点允许
echo.
pause

echo [1/3] 端口转发 手机8000 -^> 电脑8000 ...
"%ADB%" reverse tcp:8000 tcp:8000

echo [2/3] 安装 APK ...
"%ADB%" install -r "%APK%"

echo [3/3] 完成。请确保电脑后端已启动：
echo   cd d:\ai-created\couples\backend
echo   .\.venv\Scripts\uvicorn.exe app.main:app --reload --host 127.0.0.1 --port 8000
echo.
echo App 登录：手机号 13800000001  验证码 123456
pause
