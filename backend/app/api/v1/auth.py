from fastapi import APIRouter

from app.core.deps import CurrentUser, DbSession, RedisClient
from app.core.exceptions import AppException, ErrorCode
from app.core.security import decode_token
from app.schemas.auth import (
    LoginRequest,
    LogoutRequest,
    RefreshTokenRequest,
    SendSmsRequest,
    SendSmsResponse,
    WidgetTokenRequest,
)
from app.schemas.common import ok
from app.services.auth_service import (
    create_widget_token_for_user,
    issue_tokens,
    login_with_sms,
)
from app.services.sms_service import send_login_code
from app.services.user_service import get_user_by_id

router = APIRouter()


@router.post("/sms/send")
async def send_sms(body: SendSmsRequest, redis: RedisClient):
    expire_in, retry_after = await send_login_code(redis, body.phone)
    return ok(SendSmsResponse(expire_in=expire_in, retry_after=retry_after).model_dump(by_alias=True))


@router.post("/sms/login")
async def sms_login(body: LoginRequest, db: DbSession, redis: RedisClient):
    result = await login_with_sms(db, redis, body.phone, body.code)
    return ok(result.model_dump(by_alias=True))


@router.post("/token/refresh")
async def refresh_token(body: RefreshTokenRequest, db: DbSession):
    payload = decode_token(body.refresh_token)
    if payload.get("type") != "refresh":
        raise AppException(ErrorCode.UNAUTHORIZED, http_status=401)
    user = await get_user_by_id(db, payload["sub"])
    if user is None:
        raise AppException(ErrorCode.UNAUTHORIZED, http_status=401)
    tokens = await issue_tokens(user.id)
    return ok(tokens.model_dump(by_alias=True))


@router.post("/logout")
async def logout(_: LogoutRequest, _user: CurrentUser):
    return ok()


@router.post("/widget-token")
async def widget_token(body: WidgetTokenRequest, user: CurrentUser):
    result = await create_widget_token_for_user(user.id, body.device_id)
    return ok(result.model_dump(by_alias=True))
