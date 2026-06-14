from fastapi import APIRouter, Header, Query

from app.core.deps import CurrentUser, DbSession, RedisClient
from app.schemas.common import ok
from app.schemas.interaction import ReadEventsRequest, SendInteractionRequest
from app.services.catalog_service import load_catalog
from app.services.interaction_service import list_unread, mark_read, send_interaction
from app.services.timeline_service import get_timeline

router = APIRouter()


@router.get("/catalog")
async def get_catalog(version: str | None = Query(None)):
    catalog = load_catalog()
    if version and version == catalog.catalog_version:
        return ok(None)
    return ok(catalog.model_dump(by_alias=True))


@router.post("/send")
async def send_interaction_endpoint(
    body: SendInteractionRequest,
    user: CurrentUser,
    db: DbSession,
    redis: RedisClient,
    idempotency_key: str | None = Header(None, alias="X-Idempotency-Key"),
):
    result = await send_interaction(
        db,
        redis,
        user,
        body.interaction_code,
        body.source,
        body.in_reply_to_event_id,
        idempotency_key,
        body.burst_count,
    )
    return ok(result.model_dump(by_alias=True))


@router.get("/unread")
async def get_unread(user: CurrentUser, db: DbSession):
    items, total = await list_unread(db, user)
    return ok(
        {
            "items": [item.model_dump(by_alias=True) for item in items],
            "total": total,
        }
    )


@router.post("/read")
async def read_events(body: ReadEventsRequest, user: CurrentUser, db: DbSession):
    count = await mark_read(db, user, body.event_ids)
    return ok({"readCount": count})


@router.get("/timeline")
async def timeline(
    user: CurrentUser,
    db: DbSession,
    cursor: str | None = Query(None),
    limit: int = Query(20, ge=1, le=50),
    direction: str = Query("all"),
):
    result = await get_timeline(db, user, cursor, limit, direction)
    return ok(result.model_dump(by_alias=True))


@router.post("/{event_id}/read")
async def read_single_event(event_id: str, user: CurrentUser, db: DbSession):
    count = await mark_read(db, user, [event_id])
    return ok({"readCount": count})
