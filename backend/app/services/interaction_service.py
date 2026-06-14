import logging
from datetime import datetime, timezone

from redis.asyncio import Redis
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.ids import new_id
from app.core.exceptions import AppException, ErrorCode
from app.models import InteractionEvent, User
from app.schemas.interaction import SendInteractionResponse, UnreadItem, UnreadSender
from app.services.catalog_service import get_interaction
from app.services.user_service import get_pair_for_user
from app.services.push_service import notify_interaction

logger = logging.getLogger(__name__)

CALL_RATE_KEY = "rate:call:{user_id}"
SEND_RATE_KEY = "rate:send:{user_id}"


async def send_interaction(
    db: AsyncSession,
    redis: Redis,
    sender: User,
    interaction_code: str,
    source: str,
    in_reply_to_event_id: str | None,
    idempotency_key: str | None,
    burst_count: int = 1,
) -> SendInteractionResponse:
    if not sender.partner_id:
        raise AppException(ErrorCode.NOT_PAIRED, http_status=403)

    definition = get_interaction(interaction_code)
    if definition is None:
        raise AppException(ErrorCode.INTERACTION_NOT_FOUND, http_status=404)

    receiver = await db.get(User, sender.partner_id)
    if receiver is None:
        raise AppException(ErrorCode.NOT_PAIRED, http_status=403)

    if definition.requires_intimate:
        if not (sender.intimate_enabled and receiver.intimate_enabled):
            raise AppException(ErrorCode.INTIMATE_NOT_ENABLED, http_status=403)

    if interaction_code == "call":
        if await redis.exists(CALL_RATE_KEY.format(user_id=sender.id)):
            raise AppException(ErrorCode.CALL_RATE_LIMIT, http_status=429)
        await redis.setex(CALL_RATE_KEY.format(user_id=sender.id), 300, "1")

    send_count = await redis.incr(SEND_RATE_KEY.format(user_id=sender.id))
    if send_count == 1:
        await redis.expire(SEND_RATE_KEY.format(user_id=sender.id), 60)
    elif send_count > 60:
        raise AppException(ErrorCode.BAD_REQUEST, message="发送太频繁，请稍后再试", http_status=429)

    burst_count = max(1, min(burst_count, 99))

    if idempotency_key:
        existing = await db.execute(
            select(InteractionEvent).where(InteractionEvent.idempotency_key == idempotency_key)
        )
        event = existing.scalar_one_or_none()
        if event:
            return SendInteractionResponse(
                event_id=event.id,
                interaction_code=event.interaction_code,
                burst_count=event.burst_count,
                sender_id=event.sender_id,
                receiver_id=event.receiver_id,
                created_at=event.created_at,
                in_reply_to_event_id=event.in_reply_to_id,
            )

    pair = await get_pair_for_user(db, sender)
    if pair is None:
        raise AppException(ErrorCode.NOT_PAIRED, http_status=403)

    suppressed = interaction_code in (receiver.blocked_codes or [])

    event = InteractionEvent(
        id=new_id("evt"),
        pair_id=pair.id,
        sender_id=sender.id,
        receiver_id=receiver.id,
        interaction_code=interaction_code,
        burst_count=burst_count,
        source=source,
        in_reply_to_id=in_reply_to_event_id,
        suppressed=suppressed,
        idempotency_key=idempotency_key,
    )
    db.add(event)
    await db.flush()

    if not suppressed:
        await notify_interaction(db, event, sender, receiver, definition)

    return SendInteractionResponse(
        event_id=event.id,
        interaction_code=event.interaction_code,
        burst_count=event.burst_count,
        sender_id=event.sender_id,
        receiver_id=event.receiver_id,
        created_at=event.created_at,
        in_reply_to_event_id=event.in_reply_to_id,
    )


async def list_unread(db: AsyncSession, user: User) -> tuple[list[UnreadItem], int]:
    result = await db.execute(
        select(InteractionEvent)
        .where(
            InteractionEvent.receiver_id == user.id,
            InteractionEvent.read_at.is_(None),
            InteractionEvent.suppressed.is_(False),
        )
        .order_by(InteractionEvent.created_at.asc())
    )
    events = result.scalars().all()
    items: list[UnreadItem] = []
    for event in events:
        sender = await db.get(User, event.sender_id)
        if sender is None:
            continue
        definition = get_interaction(event.interaction_code)
        items.append(
            UnreadItem(
                event_id=event.id,
                interaction_code=event.interaction_code,
                burst_count=event.burst_count,
                sender=UnreadSender(
                    id=sender.id,
                    nickname=sender.nickname,
                    avatar_url=sender.avatar_url,
                ),
                created_at=event.created_at,
                reply_suggestions=definition.reply_suggestions if definition else [],
            )
        )
    return items, len(items)


async def mark_read(db: AsyncSession, user: User, event_ids: list[str]) -> int:
    result = await db.execute(
        select(InteractionEvent).where(
            InteractionEvent.id.in_(event_ids),
            InteractionEvent.receiver_id == user.id,
            InteractionEvent.read_at.is_(None),
        )
    )
    events = result.scalars().all()
    now = datetime.now(timezone.utc)
    for event in events:
        event.read_at = now
    return len(events)
