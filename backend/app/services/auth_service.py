from sqlalchemy.ext.asyncio import AsyncSession
from redis.asyncio import Redis

from app.core.config import get_settings
from app.core.security import create_access_token, create_refresh_token, create_widget_token
from app.schemas.auth import LoginResponse, TokenResponse, UserBrief, WidgetTokenResponse
from app.services.sms_service import send_login_code, verify_login_code
from app.services.user_service import create_user, get_user_by_phone


async def issue_tokens(user_id: str) -> TokenResponse:
    settings = get_settings()
    return TokenResponse(
        access_token=create_access_token(user_id),
        refresh_token=create_refresh_token(user_id),
        expires_in=settings.jwt_access_expire_minutes * 60,
    )


async def login_with_sms(
    db: AsyncSession,
    redis: Redis,
    phone: str,
    code: str,
) -> LoginResponse:
    if not await verify_login_code(redis, phone, code):
        from app.core.exceptions import AppException, ErrorCode

        raise AppException(ErrorCode.BAD_REQUEST, message="验证码错误或已过期")

    user = await get_user_by_phone(db, phone)
    is_new = user is None
    if is_new:
        user = await create_user(db, phone)

    settings = get_settings()
    return LoginResponse(
        access_token=create_access_token(user.id),
        refresh_token=create_refresh_token(user.id),
        expires_in=settings.jwt_access_expire_minutes * 60,
        is_new_user=is_new,
        user=UserBrief(
            id=user.id,
            phone=f"{phone[:3]}****{phone[-4:]}",
            nickname=user.nickname,
            avatar_url=user.avatar_url,
            partner_id=user.partner_id,
            intimate_enabled=user.intimate_enabled,
            onboarding_done=user.widget_added,
        ),
    )


async def create_widget_token_for_user(user_id: str, device_id: str) -> WidgetTokenResponse:
    settings = get_settings()
    return WidgetTokenResponse(
        widget_token=create_widget_token(user_id, device_id),
        expires_in=settings.jwt_widget_expire_days * 86400,
    )
