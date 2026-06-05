import logging

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import Device, InteractionEvent, User
from app.schemas.interaction import InteractionDefinition

logger = logging.getLogger(__name__)


async def notify_interaction(
    db: AsyncSession,
    event: InteractionEvent,
    sender: User,
    receiver: User,
    definition: InteractionDefinition,
) -> None:
    """推送桩：MVP 仅打日志，后续接 APNs / FCM。"""
    result = await db.execute(select(Device).where(Device.user_id == receiver.id))
    devices = result.scalars().all()
    title = f"💕 {definition.name}"
    body = f"来自{sender.nickname} · {definition.copy_text}"
    for device in devices:
        logger.info(
            "[PUSH STUB] user=%s channel=%s title=%s body=%s event=%s",
            receiver.id,
            device.push_channel,
            title,
            body,
            event.id,
        )
