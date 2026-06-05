import json
import random
from datetime import datetime, timedelta, timezone

from redis.asyncio import Redis
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.ids import new_id
from app.core.exceptions import AppException, ErrorCode
from app.models import Pair, User
from app.schemas.pair import CreateInviteResponse, InviteStatusResponse, JoinPairResponse, PartnerOnJoin


INVITE_TTL_SECONDS = 86400


def _generate_invite_code() -> str:
    return f"{random.randint(100000, 999999)}"


async def create_invite(user: User, redis: Redis) -> CreateInviteResponse:
    if user.partner_id:
        raise AppException(ErrorCode.ALREADY_PAIRED, http_status=409)

    code = _generate_invite_code()
    expire_at = datetime.now(timezone.utc) + timedelta(seconds=INVITE_TTL_SECONDS)
    payload = json.dumps({"inviter_id": user.id, "expire_at": expire_at.isoformat()})
    await redis.setex(f"pair:invite:{code}", INVITE_TTL_SECONDS, payload)
    await redis.setex(f"pair:invite:user:{user.id}", INVITE_TTL_SECONDS, code)

    return CreateInviteResponse(
        invite_code=code,
        qr_payload=f"couples://pair?code={code}",
        expire_at=expire_at,
    )


async def get_invite_status(user: User, redis: Redis) -> InviteStatusResponse:
    if user.partner_id:
        return InviteStatusResponse(status="completed")

    raw_code = await redis.get(f"pair:invite:user:{user.id}")
    if not raw_code:
        return InviteStatusResponse(status="expired")

    raw = await redis.get(f"pair:invite:{raw_code}")
    if not raw:
        return InviteStatusResponse(status="expired")

    data = json.loads(raw)
    return InviteStatusResponse(
        status="pending",
        invite_code=raw_code,
        expire_at=datetime.fromisoformat(data["expire_at"]),
    )


async def join_pair(
    db: AsyncSession,
    user: User,
    invite_code: str,
    redis: Redis,
) -> JoinPairResponse:
    if user.partner_id:
        raise AppException(ErrorCode.ALREADY_PAIRED, http_status=409)

    raw = await redis.get(f"pair:invite:{invite_code}")
    if not raw:
        raise AppException(ErrorCode.INVITE_INVALID, http_status=409)

    data = json.loads(raw)
    inviter_id = data["inviter_id"]
    if inviter_id == user.id:
        raise AppException(ErrorCode.BAD_REQUEST, message="不能与自己配对")

    inviter = await db.get(User, inviter_id)
    if inviter is None or inviter.deleted_at is not None:
        raise AppException(ErrorCode.INVITE_INVALID, http_status=409)
    if inviter.partner_id:
        raise AppException(ErrorCode.PARTNER_ALREADY_PAIRED, http_status=409)

    pair = Pair(
        id=new_id("pair"),
        user_a_id=inviter_id,
        user_b_id=user.id,
        anniversary=datetime.now(timezone.utc).date(),
    )
    inviter.partner_id = user.id
    user.partner_id = inviter_id
    db.add(pair)

    await redis.delete(f"pair:invite:{invite_code}")
    await redis.delete(f"pair:invite:user:{inviter_id}")

    await db.flush()

    return JoinPairResponse(
        pair_id=pair.id,
        partner=PartnerOnJoin(
            id=inviter.id,
            nickname=inviter.nickname,
            avatar_url=inviter.avatar_url,
        ),
        paired_at=pair.paired_at,
    )
