from datetime import datetime, timedelta, timezone
from typing import Any
from uuid import uuid4

from jose import JWTError, jwt

from app.core.config import get_settings

ALGORITHM = "HS256"


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


def create_access_token(subject: str, extra: dict[str, Any] | None = None) -> str:
    settings = get_settings()
    expire = _utcnow() + timedelta(minutes=settings.jwt_access_expire_minutes)
    payload = {"sub": subject, "type": "access", "exp": expire, "iat": _utcnow()}
    if extra:
        payload.update(extra)
    return jwt.encode(payload, settings.jwt_secret, algorithm=ALGORITHM)


def create_refresh_token(subject: str) -> str:
    settings = get_settings()
    expire = _utcnow() + timedelta(days=settings.jwt_refresh_expire_days)
    payload = {
        "sub": subject,
        "type": "refresh",
        "jti": str(uuid4()),
        "exp": expire,
        "iat": _utcnow(),
    }
    return jwt.encode(payload, settings.jwt_secret, algorithm=ALGORITHM)


def create_widget_token(subject: str, device_id: str) -> str:
    settings = get_settings()
    expire = _utcnow() + timedelta(days=settings.jwt_widget_expire_days)
    payload = {
        "sub": subject,
        "type": "widget",
        "device_id": device_id,
        "exp": expire,
        "iat": _utcnow(),
    }
    return jwt.encode(payload, settings.jwt_secret, algorithm=ALGORITHM)


def decode_token(token: str) -> dict[str, Any]:
    settings = get_settings()
    try:
        return jwt.decode(token, settings.jwt_secret, algorithms=[ALGORITHM])
    except JWTError as exc:
        from app.core.exceptions import AppException, ErrorCode

        raise AppException(ErrorCode.UNAUTHORIZED, http_status=401) from exc
