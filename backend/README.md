# Couples API — Python 后端

情侣互动 App 后端，基于 **FastAPI + PostgreSQL + Redis**，接口规范见 [`../doc/05-API概要设计.md`](../doc/05-API概要设计.md)。

## 技术栈

| 组件 | 选型 |
|------|------|
| 框架 | FastAPI |
| ORM | SQLAlchemy 2.0（async） |
| 数据库 | PostgreSQL 16 |
| 缓存/限频 | Redis 7 |
| 迁移 | Alembic |
| 认证 | JWT（Access / Refresh / Widget） |

## 快速开始

### 1. 启动依赖

```bash
docker compose up -d
```

### 2. 安装依赖

```bash
cd backend
python -m venv .venv

# Windows
.venv\Scripts\activate

pip install -e ".[dev]"
cp .env.example .env
```

### 3. 数据库迁移

```bash
alembic upgrade head
```

### 4. 启动 API

```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

- 文档：http://localhost:8000/docs
- 健康检查：http://localhost:8000/v1/health

## 开发说明

### 短信登录（开发模式）

`ENV=development` 且 `DEV_SMS_ENABLED=true` 时：

1. `POST /v1/auth/sms/send` — 验证码固定为 `.env` 中 `DEV_SMS_FIXED_CODE`（默认 `123456`）
2. `POST /v1/auth/sms/login` — 使用该验证码登录

### 项目结构

```
backend/
├── app/
│   ├── main.py              # FastAPI 入口
│   ├── core/                # 配置、安全、异常、依赖
│   ├── db/                  # 数据库会话
│   ├── models/              # SQLAlchemy 模型
│   ├── schemas/             # Pydantic 请求/响应
│   ├── api/v1/              # 路由
│   ├── services/            # 业务逻辑
│   └── data/                # 静态配置（MVP 互动目录）
├── alembic/                 # 数据库迁移
├── tests/
├── docker-compose.yml
└── pyproject.toml
```

### 测试

```bash
pytest
```

集成测试使用 **内存 SQLite + FakeRedis**，不连接 Docker，**不发送真实短信**（验证码由测试直接写入 Redis）。

覆盖流程：登录 → 1v1 配对 → 发送互动 → 未读/已读 → 时间线 → 亲密互动校验 → 呼叫限频 → 幂等发送。

## MVP 接口实现状态

| 模块 | 状态 |
|------|------|
| 健康检查 | ✅ |
| 认证（开发 SMS + JWT） | ✅ |
| 互动目录 | ✅ |
| 用户 / 配对 / 发送互动 | ✅ 基础实现 |
| 推送 / WebSocket | 🔲 桩实现 |

## 生产部署注意

- 修改 `JWT_SECRET`
- 关闭 `DEV_SMS_ENABLED`，接入真实短信服务
- 配置 HTTPS 与 CORS 白名单
