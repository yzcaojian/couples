import logging

from redis.asyncio import Redis

from app.core.config import get_settings
from app.core.exceptions import AppException, ErrorCode

logger = logging.getLogger(__name__)

SMS_CODE_TTL = 300
SMS_RETRY_TTL = 60


async def send_login_code(redis: Redis, phone: str) -> tuple[int, int]:
    settings = get_settings()
    retry_key = f"sms:retry:{phone}"
    if await redis.exists(retry_key):
        ttl = await redis.ttl(retry_key)
        raise AppException(
            ErrorCode.BAD_REQUEST,
            message=f"请 {ttl} 秒后再试",
            http_status=429,
        )

    code = settings.dev_sms_fixed_code if settings.dev_sms_enabled else _generate_code()
    await redis.setex(f"sms:code:{phone}", SMS_CODE_TTL, code)
    await redis.setex(retry_key, SMS_RETRY_TTL, "1")

    if settings.dev_sms_enabled:
        logger.info("[DEV SMS] phone=%s code=%s", phone, code)
    else:
        # TODO: 接入阿里云 / 腾讯云短信
        logger.info("[SMS] sent to %s", phone)

    return SMS_CODE_TTL, SMS_RETRY_TTL


async def verify_login_code(redis: Redis, phone: str, code: str) -> bool:
    settings = get_settings()
    if settings.dev_sms_enabled and code == settings.dev_sms_fixed_code:
        return True

    stored = await redis.get(f"sms:code:{phone}")
    if stored is None:
        return False
    if stored != code:
        return False
    await redis.delete(f"sms:code:{phone}")
    return True


def _generate_code() -> str:
    import random

    return f"{random.randint(100000, 999999)}"
