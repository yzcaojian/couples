from collections.abc import AsyncGenerator

import redis.asyncio as aioredis

from app.core.config import get_settings

_redis: aioredis.Redis | None = None


async def get_redis() -> aioredis.Redis:
    global _redis
    if _redis is None:
        settings = get_settings()
        if settings.use_fake_redis:
            import fakeredis.aioredis

            _redis = fakeredis.aioredis.FakeRedis(decode_responses=True)
        else:
            _redis = aioredis.from_url(settings.redis_url, decode_responses=True)
    return _redis


async def close_redis() -> None:
    global _redis
    if _redis is not None:
        await _redis.aclose()
        _redis = None


async def redis_dependency() -> AsyncGenerator[aioredis.Redis, None]:
    yield await get_redis()
