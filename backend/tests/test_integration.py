"""端到端集成测试（内存 SQLite + FakeRedis，不发送真实短信）。"""

import pytest
from httpx import AsyncClient
from redis.asyncio import Redis

from tests.helpers import auth_headers, login, seed_login_code

PHONE_A = "13800000001"
PHONE_B = "13800000002"


@pytest.mark.asyncio
async def test_login_without_sms_send(client: AsyncClient, fake_redis: Redis):
    """不调用 /auth/sms/send，仅写入验证码即可登录。"""
    await seed_login_code(fake_redis, PHONE_A)
    response = await client.post(
        "/v1/auth/sms/login",
        json={"phone": PHONE_A, "code": "123456"},
    )
    assert response.status_code == 200
    body = response.json()
    assert body["code"] == 0
    assert body["data"]["isNewUser"] is True
    assert body["data"]["accessToken"]
    assert body["data"]["user"]["partnerId"] is None


@pytest.mark.asyncio
async def test_pair_and_send_miss_you(
    client: AsyncClient,
    fake_redis: Redis,
):
    user_a = await login(client, PHONE_A, fake_redis)
    user_b = await login(client, PHONE_B, fake_redis)
    token_a = user_a["accessToken"]
    token_b = user_b["accessToken"]

    invite_resp = await client.post("/v1/pairs/invite", headers=auth_headers(token_a))
    assert invite_resp.status_code == 200
    invite_code = invite_resp.json()["data"]["inviteCode"]

    join_resp = await client.post(
        "/v1/pairs/join",
        headers=auth_headers(token_b),
        json={"inviteCode": invite_code},
    )
    assert join_resp.status_code == 200
    assert join_resp.json()["data"]["partner"]["nickname"]

    send_resp = await client.post(
        "/v1/interactions/send",
        headers=auth_headers(token_a),
        json={"interactionCode": "miss_you", "source": "app"},
    )
    assert send_resp.status_code == 200
    event_id = send_resp.json()["data"]["eventId"]

    unread_resp = await client.get("/v1/interactions/unread", headers=auth_headers(token_b))
    assert unread_resp.status_code == 200
    unread = unread_resp.json()["data"]
    assert unread["total"] == 1
    assert unread["items"][0]["eventId"] == event_id
    assert unread["items"][0]["interactionCode"] == "miss_you"

    read_resp = await client.post(
        "/v1/interactions/read",
        headers=auth_headers(token_b),
        json={"eventIds": [event_id]},
    )
    assert read_resp.status_code == 200
    assert read_resp.json()["data"]["readCount"] == 1

    unread_after = await client.get("/v1/interactions/unread", headers=auth_headers(token_b))
    assert unread_after.json()["data"]["total"] == 0

    timeline_resp = await client.get("/v1/interactions/timeline", headers=auth_headers(token_a))
    assert timeline_resp.status_code == 200
    items = timeline_resp.json()["data"]["items"]
    assert len(items) == 1
    assert items[0]["interactionCode"] == "miss_you"
    assert items[0]["direction"] == "sent"


@pytest.mark.asyncio
async def test_send_burst_count(client: AsyncClient, fake_redis: Redis):
    user_a = await login(client, "13800000003", fake_redis)
    user_b = await login(client, "13800000004", fake_redis)
    token_a = user_a["accessToken"]
    token_b = user_b["accessToken"]

    invite_code = (
        await client.post("/v1/pairs/invite", headers=auth_headers(token_a))
    ).json()["data"]["inviteCode"]
    await client.post(
        "/v1/pairs/join",
        headers=auth_headers(token_b),
        json={"inviteCode": invite_code},
    )

    send_resp = await client.post(
        "/v1/interactions/send",
        headers=auth_headers(token_a),
        json={"interactionCode": "poke", "source": "app", "burstCount": 5},
    )
    assert send_resp.status_code == 200
    assert send_resp.json()["data"]["burstCount"] == 5

    unread = (
        await client.get("/v1/interactions/unread", headers=auth_headers(token_b))
    ).json()["data"]
    assert unread["total"] == 1
    assert unread["items"][0]["burstCount"] == 5


@pytest.mark.asyncio
async def test_invite_status_completed_after_join(client: AsyncClient, fake_redis: Redis):
    user_a = await login(client, "13800000005", fake_redis)
    user_b = await login(client, "13800000006", fake_redis)
    token_a = user_a["accessToken"]
    token_b = user_b["accessToken"]

    await client.post("/v1/pairs/invite", headers=auth_headers(token_a))
    invite_code = (
        await client.post("/v1/pairs/invite", headers=auth_headers(token_a))
    ).json()["data"]["inviteCode"]
    await client.post(
        "/v1/pairs/join",
        headers=auth_headers(token_b),
        json={"inviteCode": invite_code},
    )

    status = (
        await client.get("/v1/pairs/invite/status", headers=auth_headers(token_a))
    ).json()["data"]
    assert status["status"] == "completed"


@pytest.mark.asyncio
async def test_intimate_interaction_requires_both_enabled(
    client: AsyncClient,
    fake_redis: Redis,
):
    user_a = await login(client, "13800000011", fake_redis)
    user_b = await login(client, "13800000012", fake_redis)
    token_a = user_a["accessToken"]
    token_b = user_b["accessToken"]

    invite_code = (
        await client.post("/v1/pairs/invite", headers=auth_headers(token_a))
    ).json()["data"]["inviteCode"]
    await client.post(
        "/v1/pairs/join",
        headers=auth_headers(token_b),
        json={"inviteCode": invite_code},
    )

    blocked = await client.post(
        "/v1/interactions/send",
        headers=auth_headers(token_a),
        json={"interactionCode": "kiss", "source": "app"},
    )
    assert blocked.status_code == 403
    assert blocked.json()["code"] == 40001

    await client.post(
        "/v1/users/me/intimate/enable",
        headers=auth_headers(token_a),
        json={"confirmedAdult": True},
    )
    still_blocked = await client.post(
        "/v1/interactions/send",
        headers=auth_headers(token_a),
        json={"interactionCode": "kiss", "source": "app"},
    )
    assert still_blocked.status_code == 403

    await client.post(
        "/v1/users/me/intimate/enable",
        headers=auth_headers(token_b),
        json={"confirmedAdult": True},
    )
    ok_resp = await client.post(
        "/v1/interactions/send",
        headers=auth_headers(token_a),
        json={"interactionCode": "kiss", "source": "app"},
    )
    assert ok_resp.status_code == 200


@pytest.mark.asyncio
async def test_send_without_pair_fails(client: AsyncClient, fake_redis: Redis):
    user = await login(client, "13800000021", fake_redis)
    response = await client.post(
        "/v1/interactions/send",
        headers=auth_headers(user["accessToken"]),
        json={"interactionCode": "miss_you", "source": "app"},
    )
    assert response.status_code == 403
    assert response.json()["code"] == 40002


@pytest.mark.asyncio
async def test_call_rate_limit(client: AsyncClient, fake_redis: Redis):
    user_a = await login(client, "13800000031", fake_redis)
    user_b = await login(client, "13800000032", fake_redis)
    token_a = user_a["accessToken"]
    token_b = user_b["accessToken"]

    invite_code = (
        await client.post("/v1/pairs/invite", headers=auth_headers(token_a))
    ).json()["data"]["inviteCode"]
    await client.post(
        "/v1/pairs/join",
        headers=auth_headers(token_b),
        json={"inviteCode": invite_code},
    )

    first = await client.post(
        "/v1/interactions/send",
        headers=auth_headers(token_a),
        json={"interactionCode": "call", "source": "app"},
    )
    assert first.status_code == 200

    second = await client.post(
        "/v1/interactions/send",
        headers=auth_headers(token_a),
        json={"interactionCode": "call", "source": "app"},
    )
    assert second.status_code == 429
    assert second.json()["code"] == 40003


@pytest.mark.asyncio
async def test_send_idempotency(client: AsyncClient, fake_redis: Redis):
    user_a = await login(client, "13800000041", fake_redis)
    user_b = await login(client, "13800000042", fake_redis)
    token_a = user_a["accessToken"]
    token_b = user_b["accessToken"]

    invite_code = (
        await client.post("/v1/pairs/invite", headers=auth_headers(token_a))
    ).json()["data"]["inviteCode"]
    await client.post(
        "/v1/pairs/join",
        headers=auth_headers(token_b),
        json={"inviteCode": invite_code},
    )

    headers = {
        **auth_headers(token_a),
        "X-Idempotency-Key": "test-idempotency-key-001",
    }
    payload = {"interactionCode": "poke", "source": "widget"}

    first = await client.post("/v1/interactions/send", headers=headers, json=payload)
    second = await client.post("/v1/interactions/send", headers=headers, json=payload)
    assert first.status_code == 200
    assert second.status_code == 200
    assert first.json()["data"]["eventId"] == second.json()["data"]["eventId"]

    unread = await client.get("/v1/interactions/unread", headers=auth_headers(token_b))
    assert unread.json()["data"]["total"] == 1


@pytest.mark.asyncio
async def test_users_me_shows_partner_after_pair(client: AsyncClient, fake_redis: Redis):
    user_a = await login(client, "13800000051", fake_redis)
    user_b = await login(client, "13800000052", fake_redis)
    token_a = user_a["accessToken"]
    token_b = user_b["accessToken"]

    invite_code = (
        await client.post("/v1/pairs/invite", headers=auth_headers(token_a))
    ).json()["data"]["inviteCode"]
    await client.post(
        "/v1/pairs/join",
        headers=auth_headers(token_b),
        json={"inviteCode": invite_code},
    )

    me_resp = await client.get("/v1/users/me", headers=auth_headers(token_a))
    assert me_resp.status_code == 200
    me = me_resp.json()["data"]
    assert me["partner"] is not None
    assert me["pair"] is not None
    assert me["pair"]["daysTogether"] >= 1
