# 情侣互动 App — Flutter 客户端

治愈系 UI，对接 `backend` API。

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
├── core/          # 主题、API、路由
├── data/          # 模型与仓库
└── features/      # 登录、配对、主页、接收页
```

## MVP 已实现

- 手机号 + 验证码登录（无 SMS 发送）
- 创建/输入配对码（1v1）
- 互动目录网格发送
- 轮询未读 + **沉浸式接收页**（动效 + 震动 + 音效）
- 亲密互动锁定展示
- **5 套主题色系**可切换
- **桌面 Widget**（Android 小/中尺寸 + 长按快捷发送）
- **设置**：震动/音效开关、Widget 配置

## Widget（Android）

1. 登录并配对后，进入 **设置 → 小组件配置**
2. 选择小/中 Widget 的互动，点 **保存并刷新 Widget**
3. 桌面长按 → 添加小组件 → 选 **情侣互动**
4. 点击 Widget 按钮即可发送（Deep Link: `couplesapp://send?code=miss_you`）

**iOS Widget**：需在 Xcode 中添加 Widget Extension 目标，并配置 App Group `group.com.couples.app`（见 `home_widget` 文档）。

## 真机动画体验

- **接收页**：按互动类型播放 Flutter 手绘风动效（想你了/呼叫/晚安等）
- **震动**：映射 catalog 的 `hapticPattern`（V-01/V-02/V-05）
- **音效**：优先 `assets/sounds/*.mp3`，缺失时用系统提示音
- **发送反馈**：点击互动后有 emoji _burst 动画 + 震动

真机调试：

```powershell
# Android（API 地址模拟器用 10.0.2.2）
& $flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/v1
```

将 `assets/sounds/` 下放入 `miss_you.mp3`、`call.mp3` 等可启用完整音效。
