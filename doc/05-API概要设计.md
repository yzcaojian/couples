# API 概要设计

> 版本：v1.0  
> 日期：2026-06-03  
> 关联：[PRD](./PRD-情侣互动App.md) · [交互说明稿](./04-交互说明稿与线框.md)

---

## 1. 概述

### 1.1 设计目标

- 支撑 **严格 1v1** 情侣互动：发送、接收、时间线、配对
- **无聊天**：仅互动事件信令，无自由文本消息
- **低延迟**：在线 P95 < 2s；离线走推送 + 拉取未读
- **双端 + Widget**：同一套 REST；Widget 使用短 Token 调用发送接口
- **无定位**：接口与模型均不包含位置字段

### 1.2 技术栈建议

| 层 | 建议 |
|----|------|
| API 风格 | REST JSON + WebSocket（实时信令，MVP 可仅 REST+推送） |
| 协议 | HTTPS / WSS |
| 认证 | JWT（Access + Refresh） |
| 推送 | APNs + FCM + 国内厂商通道 |
| 数据库 | PostgreSQL（主库）+ Redis（限频、在线态、配对码） |

### 1.3 环境与 Base URL

| 环境 | Base URL |
|------|----------|
| 开发 | `https://dev-api.example.com/v1` |
| 生产 | `https://api.example.com/v1` |
| WebSocket | `wss://api.example.com/v1/ws` |

---

## 2. 通用约定

### 2.1 请求头

| Header | 必填 | 说明 |
|--------|------|------|
| `Authorization` | 是* | `Bearer {accessToken}` |
| `X-Client-Platform` | 是 | `ios` / `android` / `widget_ios` / `widget_android` |
| `X-Client-Version` | 是 | App 版本，如 `0.1.0` |
| `X-Request-Id` | 否 | 客户端 UUID，便于排查 |
| `X-Idempotency-Key` | 发送接口建议 | UUID，防 Widget 重复点击 |

\* 登录、发验证码接口除外

### 2.2 统一响应结构

**成功**

```json
{
  "code": 0,
  "message": "ok",
  "data": { }
}
```

**失败**

```json
{
  "code": 40001,
  "message": "这个互动需要双方都开启亲密互动哦",
  "data": null
}
```

### 2.3 分页

查询类接口统一：

| 参数 | 类型 | 默认 | 说明 |
|------|------|------|------|
| `cursor` | string | — | 上一页返回的 `nextCursor` |
| `limit` | int | 20 | 最大 50 |

```json
{
  "items": [],
  "nextCursor": "eyJpZCI6MTIzfQ==",
  "hasMore": true
}
```

### 2.4 时间

- 服务端一律 **ISO 8601 UTC**：`2026-06-03T08:30:00Z`
- 客户端按本地时区展示

---

## 3. 错误码

| code | HTTP | 说明 | 客户端文案 |
|------|------|------|------------|
| 0 | 200 | 成功 | — |
| 40000 | 400 | 参数错误 | 请求有误，请重试 |
| 40001 | 403 | 亲密互动未双方开启 | 这个互动需要双方都开启亲密互动哦 |
| 40002 | 403 | 未配对 | 还没有绑定 TA 呢，先去配对吧 |
| 40003 | 429 | 呼叫频率限制 | 呼叫太频繁啦，5 分钟后再试 |
| 40004 | 404 | 互动类型不存在 | — |
| 40005 | 403 | 互动已被屏蔽 | — |
| 40006 | 409 | 已有伴侣，无法再配对 | 你已经绑定伴侣了 |
| 40007 | 409 | 配对码无效或过期 | 配对码不对或已过期 |
| 40008 | 409 | 对方已有伴侣 | TA 已经绑定其他人了 |
| 40100 | 401 | Token 无效或过期 | 请重新登录 |
| 40300 | 403 | 无权限访问该资源 | — |
| 40400 | 404 | 资源不存在 | — |
| 50000 | 500 | 服务器错误 | 网络走丢了，再试一次？ |

---

## 4. 认证模块

### 4.1 发送验证码

`POST /auth/sms/send`

```json
{
  "phone": "13800138000",
  "scene": "login"
}
```

| 字段 | 说明 |
|------|------|
| scene | 固定 `login` |

**响应 data**

```json
{
  "expireIn": 300,
  "retryAfter": 60
}
```

限频：同一手机号 60s 一次，日上限 10 次。

---

### 4.2 登录 / 注册

`POST /auth/sms/login`

```json
{
  "phone": "13800138000",
  "code": "123456",
  "device": {
    "deviceId": "uuid",
    "platform": "ios",
    "model": "iPhone15",
    "pushToken": "apns-token-optional"
  }
}
```

**响应 data**

```json
{
  "accessToken": "eyJ...",
  "refreshToken": "eyJ...",
  "expiresIn": 7200,
  "isNewUser": true,
  "user": {
    "id": "u_abc123",
    "phone": "138****8000",
    "nickname": "用户8000",
    "avatarUrl": null,
    "partnerId": null,
    "intimateEnabled": false,
    "onboardingDone": false
  }
}
```

---

### 4.3 刷新 Token

`POST /auth/token/refresh`

```json
{
  "refreshToken": "eyJ..."
}
```

---

### 4.4 登出

`POST /auth/logout`

```json
{
  "deviceId": "uuid"
}
```

注销当前设备 pushToken；Refresh Token 失效。

---

## 5. 用户模块

### 5.1 获取当前用户（含伴侣摘要）

`GET /users/me`

**响应 data**

```json
{
  "id": "u_abc123",
  "phone": "138****8000",
  "nickname": "小明",
  "avatarUrl": "https://cdn.../avatar.jpg",
  "birthday": "1998-05-20",
  "intimateEnabled": false,
  "partnerIntimateEnabled": true,
  "intimateAvailable": false,
  "partner": {
    "id": "u_def456",
    "nickname": "小红",
    "avatarUrl": "https://cdn.../a2.jpg",
    "presetStatus": {
      "emoji": "🌙",
      "text": "有点想你了"
    },
    "online": true,
    "lastActiveAt": "2026-06-03T08:25:00Z"
  },
  "pair": {
    "pairedAt": "2025-01-28T10:00:00Z",
    "anniversary": "2025-01-28",
    "daysTogether": 128
  },
  "settings": {
    "hapticEnabled": true,
    "soundEnabled": true,
    "soundVolume": 0.8,
    "previewBeforeSend": true,
    "defaultInteractionCode": "miss_you",
    "doNotDisturb": {
      "enabled": true,
      "start": "23:00",
      "end": "08:00",
      "allowCallBreakThrough": false
    },
    "historyRetentionDays": 90,
    "showDailyCount": true
  },
  "widgetConfig": {
    "smallCode": "miss_you",
    "mediumCodes": ["miss_you", "call", "good_night", "poke"],
    "quickActionThirdCode": "cheer_up"
  },
  "favorites": ["miss_you", "good_night", "call", "poke"],
  "blockedInteractionCodes": [],
  "unreadCount": 2,
  "widgetAdded": false
}
```

| 字段 | 说明 |
|------|------|
| `intimateAvailable` | `intimateEnabled && partnerIntimateEnabled` |
| `partner` | 未配对时为 `null` |
| `pair` | 未配对时为 `null` |

---

### 5.2 更新资料

`PATCH /users/me`

```json
{
  "nickname": "小明",
  "avatarUrl": "https://cdn.../avatar.jpg",
  "birthday": "1998-05-20"
}
```

---

### 5.3 更新设置

`PATCH /users/me/settings`

```json
{
  "hapticEnabled": true,
  "soundEnabled": true,
  "soundVolume": 0.8,
  "previewBeforeSend": false,
  "defaultInteractionCode": "miss_you",
  "doNotDisturb": {
    "enabled": true,
    "start": "23:00",
    "end": "08:00",
    "allowCallBreakThrough": false
  },
  "historyRetentionDays": 90,
  "showDailyCount": false
}
```

---

### 5.4 更新 Widget 配置

`PUT /users/me/widget-config`

```json
{
  "smallCode": "miss_you",
  "mediumCodes": ["miss_you", "call", "good_night", "poke"],
  "quickActionThirdCode": "cheer_up"
}
```

校验：互动 code 必须存在；亲密类需 `intimateAvailable`；`mediumCodes` 长度必须为 4。

---

### 5.5 收藏栏

`PUT /users/me/favorites`

```json
{
  "codes": ["miss_you", "good_night", "call", "poke", "cheer_up"]
}
```

最多 8 个，有序。

---

### 5.6 屏蔽单条互动

`PUT /users/me/blocked-interactions`

```json
{
  "codes": ["spank"]
}
```

屏蔽后：对方仍可发送，但接收方 **不推送、不进未读队列**（服务端丢弃或标记 suppressed）。

---

### 5.7 更新预设状态

`PUT /users/me/preset-status`

```json
{
  "emoji": "🌙",
  "text": "有点想你了"
}
```

枚举校验：仅允许 PRD 预设 10 种组合。  
**不推送**，伴侣下次拉 `GET /users/me` 或 WebSocket `partner.status` 更新。

---

### 5.8 上报 Widget 已添加

`POST /users/me/widget-added`

```json
{
  "added": true
}
```

---

### 5.9 心跳 / 在线态

`POST /users/me/presence`

```json
{
  "online": true
}
```

建议：App 前台每 60s 上报；后台 `online: false`。  
伴侣 `online` 由 Redis TTL 推导，超时 120s 视为离线。

---

### 5.10 注销账号

`POST /users/me/delete`

```json
{
  "confirmPhone": "13800138000",
  "code": "123456"
}
```

解绑配对、删除互动记录、失效 Token。

---

## 6. 亲密互动模块

### 6.1 开启亲密互动

`POST /users/me/intimate/enable`

```json
{
  "confirmedAdult": true
}
```

`confirmedAdult` 必须为 `true`。

---

### 6.2 关闭亲密互动

`POST /users/me/intimate/disable`

无 body。立即生效；不影响历史时间线展示。

---

## 7. 配对模块（严格 1v1）

### 7.1 创建配对码

`POST /pairs/invite`

**前置**：当前用户 `partnerId == null`

**响应 data**

```json
{
  "inviteCode": "824691",
  "qrPayload": "couples://pair?code=824691",
  "expireAt": "2026-06-04T08:00:00Z"
}
```

- 6 位数字，Redis 存储 24h
- 同一用户重复创建会使旧码失效

---

### 7.2 查询配对邀请状态（创建方轮询）

`GET /pairs/invite/status`

```json
{
  "status": "pending",
  "inviteCode": "824691",
  "expireAt": "2026-06-04T08:00:00Z"
}
```

| status | 说明 |
|--------|------|
| pending | 等待对方输入 |
| completed | 已绑定 |
| expired | 已过期 |

---

### 7.3 接受配对

`POST /pairs/join`

```json
{
  "inviteCode": "824691"
}
```

**服务端事务校验**

1. 邀请码有效未过期  
2. 当前用户无 `partnerId`  
3. 邀请方无 `partnerId`  
4. 双方不是同一人  
5. 创建 `Pair` 记录，双向写入 `partnerId`

**响应 data**

```json
{
  "pairId": "pair_xyz",
  "partner": {
    "id": "u_def456",
    "nickname": "小红",
    "avatarUrl": null
  },
  "pairedAt": "2026-06-03T08:30:00Z"
}
```

---

### 7.4 获取配对信息

`GET /pairs/me`

未配对返回 `data: null`。

---

### 7.5 更新纪念日

`PATCH /pairs/me`

```json
{
  "anniversary": "2025-01-28"
}
```

默认 `anniversary = pairedAt` 日期。

---

### 7.6 发起解绑

`POST /pairs/unbind/request`

```json
{
  "reason": "optional"
}
```

| 场景 | 行为 |
|------|------|
| 对方 7 天内确认 | 立即解绑 |
| 对方拒绝 | 保持绑定 |
| 单方发起后 7 天 | 自动解绑（冷静期） |

**响应**

```json
{
  "status": "pending_confirm",
  "cooldownEndsAt": "2026-06-10T08:30:00Z"
}
```

---

### 7.7 确认 / 拒绝解绑

`POST /pairs/unbind/confirm`

```json
{
  "accept": true
}
```

---

## 8. 互动目录模块

互动元数据 **服务端配置 + CDN 资源**，客户端可缓存。

### 8.1 获取互动列表

`GET /interactions/catalog`

| 参数 | 说明 |
|------|------|
| version | 客户端本地 catalog 版本，无则全量 |

**响应 data**

```json
{
  "catalogVersion": "20260603",
  "categories": [
    { "id": "C01", "name": "想你念你", "sort": 1 }
  ],
  "interactions": [
    {
      "code": "miss_you",
      "name": "想你了",
      "copyText": "突然好想你呀",
      "categoryId": "C01",
      "level": "daily",
      "requiresIntimate": false,
      "hapticPattern": "V-02",
      "assets": {
        "lottieUrl": "https://cdn.../miss_you.json",
        "soundUrl": "https://cdn.../miss_you.mp3",
        "previewUrl": "https://cdn.../miss_you.png",
        "lockPreviewUrl": null
      },
      "replySuggestions": [
        { "code": "miss_you", "name": "我也想你" }
      ],
      "enabled": true,
      "sort": 1
    }
  ]
}
```

| level | 枚举 |
|-------|------|
| daily / romantic / intimate / funny |

MVP 仅返回 24 个 `enabled: true` 的互动。

---

### 8.2 MVP 互动 code 对照表

| code | 名称 | 亲密 |
|------|------|------|
| `miss_you` | 想你了 | 否 |
| `call` | 呼叫 | 否 |
| `nudge_me` | 快理我 | 否 |
| `good_morning` | 早安 | 否 |
| `good_night` | 晚安 | 否 |
| `kiss` | 亲亲 | 是 |
| `hug_tight` | 抱紧紧 | 是* |
| `poke` | 戳戳 | 否 |
| `spank` | 打屁股 | 是 |
| `sleepy` | 困了 | 否 |
| `hungry` | 好饿呀 | 否 |
| `tired` | 累了 | 否 |
| `working` | 在工作 | 否 |
| `happy` | 开心 | 否 |
| `wronged` | 委屈 | 否 |
| `need_comfort` | 求安慰 | 否 |
| `drink_water` | 多喝水 | 否 |
| `eat_reminder` | 记得吃饭 | 否 |
| `wait_me` | 等我 | 否 |
| `safe_trip` | 路上小心 | 否 |
| `cheer_up` | 加油鸭 | 否 |
| `sorry` | 对不起 | 否 |
| `forgiven` | 原谅你 | 否 |
| `anniversary` | 纪念日快乐 | 否 |

\* `hug_tight` 浪漫类，MVP 与 PRD 一致：需双方开启亲密后可发。

---

## 9. 互动事件模块（核心）

### 9.1 发送互动

`POST /interactions/send`

```json
{
  "interactionCode": "miss_you",
  "source": "app",
  "inReplyToEventId": null
}
```

| 字段 | 说明 |
|------|------|
| source | `app` / `widget` / `quick_action` / `reply` |
| inReplyToEventId | 「回一个」时填原事件 ID |

**服务端流程**

```
鉴权 → 校验已配对 → 校验 interactionCode
→ 校验亲密开关 / 屏蔽列表 / 呼叫限频( Redis )
→ 写 interaction_events
→ 推送接收方 + WebSocket 事件
→ 若接收方勿扰：仍入库，推送按规则降级
→ 返回 event
```

**响应 data**

```json
{
  "eventId": "evt_789",
  "interactionCode": "miss_you",
  "senderId": "u_abc123",
  "receiverId": "u_def456",
  "createdAt": "2026-06-03T08:30:05Z",
  "inReplyToEventId": null
}
```

**呼叫限频**：Redis key `rate:call:{userId}` TTL 300s。

---

### 9.2 未读列表

`GET /interactions/unread`

```json
{
  "items": [
    {
      "eventId": "evt_789",
      "interactionCode": "miss_you",
      "sender": {
        "id": "u_def456",
        "nickname": "小红",
        "avatarUrl": "..."
      },
      "createdAt": "2026-06-03T08:30:05Z",
      "replySuggestions": [
        { "code": "miss_you", "name": "我也想你" }
      ]
    }
  ],
  "total": 2
}
```

App 前台 / 唤醒时拉取；逐条播放接收动画。

---

### 9.3 标记已读

`POST /interactions/read`

```json
{
  "eventIds": ["evt_789", "evt_790"]
}
```

或单条：`POST /interactions/{eventId}/read`

---

### 9.4 时间线

`GET /interactions/timeline`

| 参数 | 说明 |
|------|------|
| cursor | 分页 |
| limit | 默认 20 |
| direction | `all` / `sent` / `received` |
| since | ISO 日期，可选 |

**响应 items**

```json
{
  "eventId": "evt_789",
  "interactionCode": "miss_you",
  "interactionName": "想你了",
  "direction": "received",
  "peer": {
    "id": "u_def456",
    "nickname": "小红"
  },
  "createdAt": "2026-06-03T08:30:05Z",
  "readAt": "2026-06-03T08:31:00Z"
}
```

仅返回当前配对双方记录；保留策略按 `historyRetentionDays` 过滤。

---

### 9.5 今日统计

`GET /interactions/stats/today`

```json
{
  "total": 5,
  "sent": 3,
  "received": 2,
  "topCode": "miss_you"
}
```

---

### 9.6 本周统计（我们页）

`GET /interactions/stats/week`

```json
{
  "total": 12,
  "topCode": "miss_you",
  "topName": "想你了"
}
```

---

## 10. 设备与推送模块

### 10.1 注册推送 Token

`PUT /devices/push-token`

```json
{
  "deviceId": "uuid",
  "platform": "ios",
  "token": "apns-device-token",
  "channel": "apns"
}
```

| channel | 说明 |
|---------|------|
| apns | iOS |
| fcm | Android 海外 |
| huawei / xiaomi / oppo / vivo | 国内厂商 |

---

### 10.2 Widget 专用 Token（可选，推荐）

Widget Extension 使用 **短效 scoped token**，避免暴露 Refresh Token。

`POST /auth/widget-token`

```json
{
  "deviceId": "uuid"
}
```

**响应**

```json
{
  "widgetToken": "wt_...",
  "expiresIn": 2592000
}
```

Widget 请求头：`Authorization: Bearer {widgetToken}`，仅允许 `POST /interactions/send` 与 `GET /users/me`（精简版）。

---

## 11. WebSocket 实时信令

### 11.1 连接

`WSS /v1/ws?token={accessToken}`

连接后服务端推送 JSON 帧：

```json
{
  "type": "interaction.received",
  "payload": {
    "eventId": "evt_789",
    "interactionCode": "miss_you",
    "senderId": "u_def456",
    "createdAt": "2026-06-03T08:30:05Z"
  }
}
```

### 11.2 事件类型

| type | 说明 |
|------|------|
| `interaction.received` | 收到新互动 |
| `partner.status` | 伴侣预设状态变更 |
| `partner.presence` | 在线态变更 |
| `partner.intimate` | 伴侣亲密开关变更 |
| `pair.unbind_requested` | 对方发起解绑 |

### 11.3 MVP 策略

- **可降级**：仅 REST + 推送 + 拉 `/interactions/unread`
- v1.0 建议上线 WebSocket 以降低延迟

---

## 12. 推送 Payload 约定

### 12.1 互动推送（APNs / FCM）

```json
{
  "type": "interaction",
  "eventId": "evt_789",
  "interactionCode": "miss_you",
  "interactionName": "想你了",
  "senderNickname": "小明",
  "copyText": "突然好想你呀"
}
```

**通知标题**：`💕 想你了`  
**通知正文**：`来自小明 · 突然好想你呀`

亲密类：Android 锁屏可用 `lockPreviewUrl` 模糊图；iOS `mutable-content` 供 Notification Service Extension 处理。

### 12.2 勿扰逻辑（服务端）

```
if 接收方勿扰时段 && !(呼叫 && allowCallBreakThrough):
  若亲密类 → 不推送（仅入库）
  若日常类 → 延迟到勿扰结束合并推送
若 呼叫 && allowCallBreakThrough → 高优先级推送
```

---

## 13. 数据库模型

### 13.1 users

| 字段 | 类型 | 说明 |
|------|------|------|
| id | varchar PK | `u_` 前缀 |
| phone | varchar UNIQUE | 手机号 |
| nickname | varchar | |
| avatar_url | varchar | |
| birthday | date | nullable |
| partner_id | varchar UNIQUE nullable | **严格 1v1** |
| intimate_enabled | bool | default false |
| preset_status_emoji | varchar | |
| preset_status_text | varchar | |
| settings | jsonb | |
| widget_config | jsonb | |
| favorites | jsonb | string[] |
| blocked_codes | jsonb | string[] |
| widget_added | bool | |
| created_at | timestamptz | |
| deleted_at | timestamptz | soft delete |

**约束**：`partner_id` 自引用 FK；应用层 + 触发器保证双向一致。

### 13.2 pairs

| 字段 | 类型 | 说明 |
|------|------|------|
| id | varchar PK | |
| user_a_id | varchar | 邀请方 |
| user_b_id | varchar | 加入方 |
| paired_at | timestamptz | |
| anniversary | date | |
| unbind_status | enum | null / pending / cooldown |
| unbind_requested_by | varchar | |
| unbind_requested_at | timestamptz | |

### 13.3 interaction_events

| 字段 | 类型 | 说明 |
|------|------|------|
| id | varchar PK | `evt_` |
| pair_id | varchar FK | |
| sender_id | varchar | |
| receiver_id | varchar | |
| interaction_code | varchar | |
| source | varchar | app/widget/... |
| in_reply_to_id | varchar nullable | |
| read_at | timestamptz nullable | |
| suppressed | bool | 被屏蔽时为 true |
| created_at | timestamptz | |

索引：`(receiver_id, read_at, created_at DESC)`，`(pair_id, created_at DESC)`

### 13.4 interaction_definitions

配置表或 JSON 文件；字段与 catalog API 一致。

### 13.5 devices

| 字段 | 类型 |
|------|------|
| user_id | varchar |
| device_id | varchar |
| platform | varchar |
| push_token | varchar |
| push_channel | varchar |
| updated_at | timestamptz |

---

## 14. 安全与限流

| 项 | 策略 |
|----|------|
| HTTPS | 强制 |
| JWT | Access 2h，Refresh 30d |
| 配对 | 事务 + 唯一约束 |
| 发送频率 | 全局 60/min/user；呼叫 1/5min |
| 幂等 | `X-Idempotency-Key` 24h 去重 |
| 鉴权 | 仅能向 `partnerId` 发送；仅能读自己 pair 的时间线 |

---

## 15. 接口清单汇总

| 方法 | 路径 | MVP | 说明 |
|------|------|-----|------|
| POST | /auth/sms/send | ✅ | 验证码 |
| POST | /auth/sms/login | ✅ | 登录 |
| POST | /auth/token/refresh | ✅ | 刷新 |
| POST | /auth/logout | ✅ | 登出 |
| POST | /auth/widget-token | ✅ | Widget Token |
| GET | /users/me | ✅ | 当前用户 |
| PATCH | /users/me | ✅ | 资料 |
| PATCH | /users/me/settings | ✅ | 设置 |
| PUT | /users/me/widget-config | ✅ | Widget |
| PUT | /users/me/favorites | ✅ | 收藏 |
| PUT | /users/me/preset-status | ✅ | 状态 |
| POST | /users/me/intimate/enable | ✅ | 开亲密 |
| POST | /users/me/intimate/disable | ✅ | 关亲密 |
| POST | /users/me/presence | ✅ | 在线 |
| POST | /users/me/widget-added | ✅ | Widget 标记 |
| POST | /pairs/invite | ✅ | 创建配对码 |
| GET | /pairs/invite/status | ✅ | 邀请状态 |
| POST | /pairs/join | ✅ | 加入配对 |
| GET | /pairs/me | ✅ | 配对信息 |
| PATCH | /pairs/me | ⬜ | 纪念日 |
| POST | /pairs/unbind/request | ⬜ | v1.0 解绑 |
| GET | /interactions/catalog | ✅ | 互动目录 |
| POST | /interactions/send | ✅ | **发送** |
| GET | /interactions/unread | ✅ | 未读 |
| POST | /interactions/read | ✅ | 已读 |
| GET | /interactions/timeline | ✅ | 时间线 |
| GET | /interactions/stats/today | ⬜ | P2 |
| GET | /interactions/stats/week | ⬜ | P1 |
| PUT | /devices/push-token | ✅ | 推送 |
| WSS | /ws | ⬜ | v1.0 |

---

## 16. 典型时序

### 16.1 发送「想你了」

```mermaid
sequenceDiagram
    participant A as 用户A App
    participant S as API Server
    participant R as Redis
    participant P as Push
    participant B as 用户B App

    A->>S: POST /interactions/send {miss_you}
    S->>S: 校验配对/亲密/屏蔽
    S->>R: 检查限频
    S->>S: INSERT interaction_events
    S-->>A: 200 {eventId}
    S->>P: 推送至 B
    S->>B: WS interaction.received (可选)
    B->>S: GET /interactions/unread (若离线后)
    B->>S: POST /interactions/read
```

### 16.2 Widget 发送

```mermaid
sequenceDiagram
    participant W as Widget
    participant S as API Server

    W->>S: POST /interactions/send (widgetToken)
    S-->>W: 200 {eventId}
    Note over W: 显示「已发送♥」
```

---

## 17. 变更记录

| 版本 | 日期 | 变更 |
|------|------|------|
| v1.0 | 2026-06-03 | 初稿：REST + WS + 数据模型 + MVP 24 code |

---

**关联文档**：[PRD](./PRD-情侣互动App.md) · [Widget 交互稿](./02-Widget交互稿与用户文案.md)
