import base64
import json
from datetime import datetime

from sqlalchemy import or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import InteractionEvent, User
from app.schemas.interaction import TimelineItem, TimelinePeer, TimelineResponse
from app.services.catalog_service import get_interaction_map
from app.services.user_service import get_pair_for_user


def _encode_cursor(created_at: datetime, event_id: str) -> str:
    raw = json.dumps({"t": created_at.isoformat(), "id": event_id})
    return base64.urlsafe_b64encode(raw.encode()).decode()


def _decode_cursor(cursor: str) -> tuple[datetime, str]:
    raw = json.loads(base64.urlsafe_b64decode(cursor.encode()).decode())
    return datetime.fromisoformat(raw["t"]), raw["id"]


async def get_timeline(
    db: AsyncSession,
    user: User,
    cursor: str | None,
    limit: int,
    direction: str,
) -> TimelineResponse:
    pair = await get_pair_for_user(db, user)
    if pair is None:
        return TimelineResponse(items=[], next_cursor=None, has_more=False)

    limit = min(max(limit, 1), 50)
    query = select(InteractionEvent).where(InteractionEvent.pair_id == pair.id)

    if direction == "sent":
        query = query.where(InteractionEvent.sender_id == user.id)
    elif direction == "received":
        query = query.where(InteractionEvent.receiver_id == user.id)

    if cursor:
        cursor_time, cursor_id = _decode_cursor(cursor)
        query = query.where(
            or_(
                InteractionEvent.created_at < cursor_time,
                (InteractionEvent.created_at == cursor_time) & (InteractionEvent.id < cursor_id),
            )
        )

    query = query.order_by(InteractionEvent.created_at.desc(), InteractionEvent.id.desc()).limit(limit + 1)
    result = await db.execute(query)
    events = list(result.scalars().all())

    has_more = len(events) > limit
    if has_more:
        events = events[:limit]

    catalog = get_interaction_map()
    items: list[TimelineItem] = []
    for event in events:
        is_sent = event.sender_id == user.id
        peer_id = event.receiver_id if is_sent else event.sender_id
        peer = await db.get(User, peer_id)
        definition = catalog.get(event.interaction_code)
        items.append(
            TimelineItem(
                event_id=event.id,
                interaction_code=event.interaction_code,
                interaction_name=definition.name if definition else event.interaction_code,
                direction="sent" if is_sent else "received",
                peer=TimelinePeer(id=peer_id, nickname=peer.nickname if peer else "TA"),
                created_at=event.created_at,
                read_at=event.read_at,
            )
        )

    next_cursor = None
    if has_more and events:
        last = events[-1]
        next_cursor = _encode_cursor(last.created_at, last.id)

    return TimelineResponse(items=items, next_cursor=next_cursor, has_more=has_more)
