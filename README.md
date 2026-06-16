# 情侣互动 App (Couples)

一键向伴侣发送「想你了」等互动，无需聊天。MVP 含 Flutter 客户端 + FastAPI 后端。

**当前版本：v1.2**（设计系统 + USB 真机调试 + 未读轮询修复）

## 仓库结构

| 目录 | 说明 |
|------|------|
| [`mobile/`](./mobile/) | Flutter 客户端（Web / Android / iOS） |
| [`backend/`](./backend/) | FastAPI + SQLite + FakeRedis |
| [`doc/`](./doc/) | PRD、视觉规范、交互稿、API 设计 |
| [`scripts/`](./scripts/) | 开发脚本、资源生成 |

## 快速开始

**后端**（终端 1）：

```powershell
cd backend
.\.venv\Scripts\uvicorn.exe app.main:app --reload --host 127.0.0.1 --port 8000
```

**Web 客户端**（终端 2，用户 B）：

```powershell
cd mobile
flutter pub get
flutter run -d chrome --web-port 5173
```

打开 http://localhost:5173 ，登录 `13800000002` / `123456`。

**Android 真机**（用户 A，USB 推荐）：

```powershell
# 手机 USB 调试连接后
scripts\install-phone-usb.bat
```

开发登录：验证码固定 **123456**。双人测试用 `13800000001` / `13800000002`。

## UI 与设计系统（v1.2）

- 5 套可切换主题色，共享组件 [`app_ui.dart`](./mobile/lib/core/theme/app_ui.dart)
- 扁平边框卡片（Restrained）；接收页 `accentLight` 全屏（Committed）
- 连点发送 debounce 600ms；未读 2s 轮询

详细说明：

- [UI 实现与设计系统 v1.2](./doc/06-UI实现与设计系统.md)
- [交互说明稿 v1.2](./doc/04-交互说明稿与线框.md)
- [治愈系视觉规范 v1.1](./doc/01-治愈系视觉规范.md)

## 开发脚本

| 脚本 | 用途 |
|------|------|
| `scripts/install-phone-usb.bat` | USB 安装 APK + 端口转发 |
| `scripts/dev_clear_unread.py` | 清空测试账号未读 |
| `scripts/dev_unpair.py` | 解除测试配对 |
| `scripts/open-firewall-8000.bat` | WiFi 模式放行 8000 端口 |

## 文档索引

| 文档 | 内容 |
|------|------|
| [PRD](./doc/PRD-情侣互动App.md) | 产品需求 |
| [视觉规范](./doc/01-治愈系视觉规范.md) | 色板、圆角、组件 |
| [交互稿](./doc/04-交互说明稿与线框.md) | 页面线框与流程 |
| [UI 实现](./doc/06-UI实现与设计系统.md) | 代码级设计系统 |
| [API 设计](./doc/05-API概要设计.md) | 接口概要 |

## 远程仓库

https://github.com/yzcaojian/couples
