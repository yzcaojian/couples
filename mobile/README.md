# 情侣互动 App — Flutter 客户端

治愈系 UI，对接 `backend` API。设计系统见 [`doc/06-UI实现与设计系统.md`](../doc/06-UI实现与设计系统.md)。

## 环境要求

- Flutter 3.32+ / Dart 3.8+（本机已安装于 `%LOCALAPPDATA%\flutter`）
- 后端运行在 `http://127.0.0.1:8000`（无需 Docker，默认 SQLite + FakeRedis）

## 国内网络（推荐）

PowerShell 中先设置镜像再运行 Flutter：

```powershell
$env:PUB_HOSTED_URL = "https://pub.flutter-io.cn"
$env:FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn"
$flutter = "$env:LOCALAPPDATA\flutter\bin\flutter.bat"
```

## 首次初始化

平台目录已生成；若需重建：

```powershell
cd mobile
& $flutter create . --project-name couples_app --org com.couples --platforms=web,android,ios
& $flutter pub get
```

## 启动后端（另开终端）

```powershell
cd backend
.\.venv\Scripts\uvicorn.exe app.main:app --reload --host 127.0.0.1 --port 8000
```

## 运行客户端

```powershell
cd mobile
& $flutter pub get

# Web 调试（最快，当前端口 5173）
& $flutter run -d chrome --web-port 5173

# Android 模拟器（API 地址需改）
& $flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/v1
```

## 开发登录

- 验证码固定 **123456**（不发送短信）
- 默认预填手机号 `13800000001`
- 测试配对：两个实例分别登录 `13800000001` / `13800000002`

## 目录结构

```
lib/
├── main.dart / app.dart
├── core/
│   ├── theme/          # app_color_palette, app_theme, app_ui, theme_picker
│   ├── api/            # HTTP 客户端
│   └── router/         # GoRouter
├── data/               # 模型与仓库
└── features/           # 登录、配对、主页、接收、设置
```

## UI 与设计系统

| 文件 | 说明 |
|------|------|
| `core/theme/app_color_palette.dart` | 5 套主题色 token |
| `core/theme/app_ui.dart` | `AppSurface`、`AppBanner`、`AppQuoteBubble` 等 |
| `core/theme/app_theme.dart` | Material ThemeData（扁平卡片、focus 输入框） |

**页面策略**

- **主页 / 配对 / 登录**：Restrained accent，边框卡片，无 shadow 叠层
- **接收页**：`accentLight` 全屏沉浸 + 白 copyText 气泡
- **连点发送**：600ms debounce 合并为 `burstCount`

## MVP 已实现

- 手机号 + 验证码登录（无 SMS 发送）
- 6 位邀请码配对（1v1，2s 轮询检测）
- 主页：伴侣状态、分类互动 grid、连点倍数发送
- 轮询未读 + **沉浸式接收页**（Lottie/动效 + 震动 + 音效）
- 亲密互动锁定展示
- **5 套主题色系**可切换（登录 / 设置 / 主页更多菜单）
- **桌面 Widget**（Android 小/中尺寸 + 长按快捷发送）
- **设置**：震动/音效开关、Widget 配置、主题切换

## Widget（Android）

1. 登录并配对后，进入 **设置 → 小组件配置**
2. 选择小/中 Widget 的互动，点 **保存并刷新 Widget**
3. 桌面长按 → 添加小组件 → 选 **情侣互动**
4. 点击 Widget 按钮即可发送（Deep Link: `couplesapp://send?code=miss_you`）

**iOS Widget**：需在 Xcode 中添加 Widget Extension 目标，并配置 App Group `group.com.couples.app`（见 `home_widget` 文档）。

## 真机动画体验

- **接收页**：按互动类型播放 Lottie（优先）或 Flutter 手绘风动效
- **震动**：映射 catalog 的 `hapticPattern`（V-01/V-02/V-05）
- **音效**：`assets/sounds/*.wav`，缺失时用系统提示音
- **发送反馈**：连点 overlay emoji ×N + debounce 发送 + SnackBar

## 真机调试（v1.2 推荐 USB）

Android 真机默认 API：`http://127.0.0.1:8000/v1`（经 USB 隧道，不依赖 WiFi）。

```powershell
# 1. 后端（127.0.0.1 即可）
cd backend
.\.venv\Scripts\uvicorn.exe app.main:app --reload --host 127.0.0.1 --port 8000

# 2. USB 连接手机并开启调试后
..\scripts\install-phone-usb.bat

# 3. 重新打包（改代码后）
$env:JAVA_HOME = "D:\Program Files\Android\Android Studio\jbr"
flutter build apk --debug
```

**同一 WiFi 模式**：修改 `lib/core/config/api_config.dart` 中 `_androidDevLanBase` 为电脑局域网 IP，运行 `scripts\open-firewall-8000.bat`（管理员），后端用 `--host 0.0.0.0`。

**Android 模拟器**：

```powershell
& $flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/v1
```

## 相关文档

- [根目录 README](../README.md)
- [视觉规范 v1.1](../doc/01-治愈系视觉规范.md)
- [交互稿 v1.2](../doc/04-交互说明稿与线框.md)
- [UI 实现与设计系统 v1.2](../doc/06-UI实现与设计系统.md)
