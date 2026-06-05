from pydantic import BaseModel, Field


class PushTokenRequest(BaseModel):
    device_id: str = Field(..., alias="deviceId")
    platform: str
    token: str
    channel: str

    model_config = {"populate_by_name": True}
