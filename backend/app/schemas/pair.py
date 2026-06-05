from datetime import datetime

from pydantic import BaseModel, Field


class CreateInviteResponse(BaseModel):
    invite_code: str = Field(..., alias="inviteCode")
    qr_payload: str = Field(..., alias="qrPayload")
    expire_at: datetime = Field(..., alias="expireAt")

    model_config = {"populate_by_name": True}


class InviteStatusResponse(BaseModel):
    status: str
    invite_code: str | None = Field(None, alias="inviteCode")
    expire_at: datetime | None = Field(None, alias="expireAt")

    model_config = {"populate_by_name": True}


class JoinPairRequest(BaseModel):
    invite_code: str = Field(..., alias="inviteCode")

    model_config = {"populate_by_name": True}


class PartnerOnJoin(BaseModel):
    id: str
    nickname: str
    avatar_url: str | None = Field(None, alias="avatarUrl")

    model_config = {"populate_by_name": True}


class JoinPairResponse(BaseModel):
    pair_id: str = Field(..., alias="pairId")
    partner: PartnerOnJoin
    paired_at: datetime = Field(..., alias="pairedAt")

    model_config = {"populate_by_name": True}


class PairMeResponse(BaseModel):
    pair_id: str = Field(..., alias="pairId")
    partner: PartnerOnJoin
    paired_at: datetime = Field(..., alias="pairedAt")
    anniversary: str | None = None

    model_config = {"populate_by_name": True}


class UpdateAnniversaryRequest(BaseModel):
    anniversary: str
