from typing import Annotated

from fastapi import Depends, Header
from redis.asyncio import Redis
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AppException, ErrorCode
from app.core.redis import redis_dependency
from app.core.security import decode_token
from app.db.session import get_db
from app.models import User
from app.services.user_service import get_user_by_id

DbSession = Annotated[AsyncSession, Depends(get_db)]
RedisClient = Annotated[Redis, Depends(redis_dependency)]


async def get_current_user(
    db: DbSession,
    authorization: Annotated[str | None, Header()] = None,
) -> User:
    if not authorization or not authorization.startswith("Bearer "):
        raise AppException(ErrorCode.UNAUTHORIZED, http_status=401)
    token = authorization.removeprefix("Bearer ").strip()
    payload = decode_token(token)
    if payload.get("type") not in ("access", "widget"):
        raise AppException(ErrorCode.UNAUTHORIZED, http_status=401)
    user_id = payload.get("sub")
    if not user_id:
        raise AppException(ErrorCode.UNAUTHORIZED, http_status=401)
    user = await get_user_by_id(db, user_id)
    if user is None or user.deleted_at is not None:
        raise AppException(ErrorCode.UNAUTHORIZED, http_status=401)
    return user


CurrentUser = Annotated[User, Depends(get_current_user)]
