from fastapi import APIRouter
from sqlalchemy import select

from app.core.deps import CurrentUser, DbSession
from app.models import Device
from app.schemas.common import ok
from app.schemas.device import PushTokenRequest

router = APIRouter()


@router.put("/push-token")
async def register_push_token(body: PushTokenRequest, user: CurrentUser, db: DbSession):
    result = await db.execute(
        select(Device).where(Device.user_id == user.id, Device.device_id == body.device_id)
    )
    device = result.scalar_one_or_none()
    if device is None:
        device = Device(
            user_id=user.id,
            device_id=body.device_id,
            platform=body.platform,
            push_token=body.token,
            push_channel=body.channel,
        )
        db.add(device)
    else:
        device.push_token = body.token
        device.push_channel = body.channel
        device.platform = body.platform
    await db.flush()
    return ok({"registered": True})
