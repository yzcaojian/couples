# 情侣互动 App (Couples)

一键向伴侣发送「想你了」等互动，无需聊天。MVP 含 Flutter 客户端 + FastAPI 后端。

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

**客户端**（终端 2）：

```powershell
cd mobile
flutter pub get
flutter run -d chrome --web-port 5173
```

开发登录：手机号任意，验证码固定 **123456**。双人测试用 `13800000001` / `13800000002`。

## UI 与设计系统

当前客户端 UI 按 **Restrained 产品 register** 实现（impeccable 规范）：

- 5 套可切换主题色（粉/红/蓝/绿/紫），token 见 [`app_color_palette.dart`](./mobile/lib/core/theme/app_color_palette.dart)
- 共享组件见 [`app_ui.dart`](./mobile/lib/core/theme/app_ui.dart)（`AppSurface`、`AppBanner`、`AppQuoteBubble` 等）
- 扁平边框卡片，无 elevation 叠层阴影
- 接收页为唯一 **Committed** 全屏（`accentLight` 背景）

详细说明：

- [治愈系视觉规范 v1.1](./doc/01-治愈系视觉规范.md) — 色板与组件 token
- [交互说明稿 v1.1](./doc/04-交互说明稿与线框.md) — 已实现页面与连点发送时序

## 文档索引

| 文档 | 内容 |
|------|------|
| [PRD](./doc/PRD-情侣互动App.md) | 产品需求 |
| [视觉规范](./doc/01-治愈系视觉规范.md) | 色板、圆角、组件 |
| [交互稿](./doc/04-交互说明稿与线框.md) | 页面线框与流程 |
| [API 设计](./doc/05-API概要设计.md) | 接口概要 |

## 远程仓库

https://github.com/yzcaojian/couples
