from fastapi import APIRouter

from app.core.deps import CurrentUser, DbSession, RedisClient
from app.schemas.common import ok
from app.schemas.pair import JoinPairRequest, UpdateAnniversaryRequest
from app.services.pair_service import create_invite, get_invite_status, join_pair
from app.services.user_service import build_user_me, get_pair_for_user

router = APIRouter()


@router.post("/invite")
async def create_pair_invite(user: CurrentUser, redis: RedisClient):
    result = await create_invite(user, redis)
    return ok(result.model_dump(by_alias=True))


@router.get("/invite/status")
async def invite_status(user: CurrentUser, redis: RedisClient):
    result = await get_invite_status(user, redis)
    return ok(result.model_dump(by_alias=True))


@router.post("/join")
async def join_pair_endpoint(body: JoinPairRequest, user: CurrentUser, db: DbSession, redis: RedisClient):
    result = await join_pair(db, user, body.invite_code, redis)
    return ok(result.model_dump(by_alias=True))


@router.get("/me")
async def get_pair_me(user: CurrentUser, db: DbSession):
    if not user.partner_id:
        return ok(None)
    pair = await get_pair_for_user(db, user)
    partner = user.partner
    if pair is None or partner is None:
        return ok(None)
    from app.schemas.pair import PairMeResponse, PartnerOnJoin

    return ok(
        PairMeResponse(
            pair_id=pair.id,
            partner=PartnerOnJoin(
                id=partner.id,
                nickname=partner.nickname,
                avatar_url=partner.avatar_url,
            ),
            paired_at=pair.paired_at,
            anniversary=str(pair.anniversary) if pair.anniversary else None,
        ).model_dump(by_alias=True)
    )


@router.patch("/me")
async def update_pair_anniversary(body: UpdateAnniversaryRequest, user: CurrentUser, db: DbSession):
    from datetime import date

    pair = await get_pair_for_user(db, user)
    if pair is None:
        from app.core.exceptions import AppException, ErrorCode

        raise AppException(ErrorCode.NOT_PAIRED, http_status=403)
    pair.anniversary = date.fromisoformat(body.anniversary)
    await db.flush()
    return ok({"anniversary": body.anniversary})
