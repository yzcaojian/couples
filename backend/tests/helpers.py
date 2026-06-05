"""测试辅助：不调用短信接口，直接向 Redis 写入验证码后登录。"""

from httpx import AsyncClient
from redis.asyncio import Redis

TEST_CODE = "123456"


async def seed_login_code(redis: Redis, phone: str, code: str = TEST_CODE) -> None:
    await redis.setex(f"sms:code:{phone}", 300, code)


async def login(client: AsyncClient, phone: str, redis: Redis) -> dict:
    await seed_login_code(redis, phone)
    response = await client.post(
        "/v1/auth/sms/login",
        json={"phone": phone, "code": TEST_CODE},
    )
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["code"] == 0
    return body["data"]


def auth_headers(access_token: str) -> dict[str, str]:
    return {
        "Authorization": f"Bearer {access_token}",
        "X-Client-Platform": "ios",
        "X-Client-Version": "0.1.0-test",
    }
