from datetime import datetime

from pydantic import BaseModel, Field


class InteractionAssets(BaseModel):
    lottie_url: str = Field(..., alias="lottieUrl")
    sound_url: str = Field(..., alias="soundUrl")
    preview_url: str = Field(..., alias="previewUrl")
    lock_preview_url: str | None = Field(None, alias="lockPreviewUrl")

    model_config = {"populate_by_name": True}


class ReplySuggestion(BaseModel):
    code: str
    name: str


class InteractionDefinition(BaseModel):
    code: str
    name: str
    copy_text: str = Field(..., alias="copyText")
    category_id: str = Field(..., alias="categoryId")
    level: str
    requires_intimate: bool = Field(..., alias="requiresIntimate")
    haptic_pattern: str = Field(..., alias="hapticPattern")
    assets: InteractionAssets
    reply_suggestions: list[ReplySuggestion] = Field(
        default_factory=list, alias="replySuggestions"
    )
    enabled: bool = True
    sort: int = 0

    model_config = {"populate_by_name": True}


class CategoryDefinition(BaseModel):
    id: str
    name: str
    sort: int


class CatalogResponse(BaseModel):
    catalog_version: str = Field(..., alias="catalogVersion")
    categories: list[CategoryDefinition]
    interactions: list[InteractionDefinition]

    model_config = {"populate_by_name": True}


class SendInteractionRequest(BaseModel):
    interaction_code: str = Field(..., alias="interactionCode")
    source: str = "app"
    burst_count: int = Field(1, alias="burstCount", ge=1, le=99)
    in_reply_to_event_id: str | None = Field(None, alias="inReplyToEventId")

    model_config = {"populate_by_name": True}


class SendInteractionResponse(BaseModel):
    event_id: str = Field(..., alias="eventId")
    interaction_code: str = Field(..., alias="interactionCode")
    burst_count: int = Field(1, alias="burstCount")
    sender_id: str = Field(..., alias="senderId")
    receiver_id: str = Field(..., alias="receiverId")
    created_at: datetime = Field(..., alias="createdAt")
    in_reply_to_event_id: str | None = Field(None, alias="inReplyToEventId")

    model_config = {"populate_by_name": True}


class UnreadSender(BaseModel):
    id: str
    nickname: str
    avatar_url: str | None = Field(None, alias="avatarUrl")

    model_config = {"populate_by_name": True}


class UnreadItem(BaseModel):
    event_id: str = Field(..., alias="eventId")
    interaction_code: str = Field(..., alias="interactionCode")
    burst_count: int = Field(1, alias="burstCount")
    sender: UnreadSender
    created_at: datetime = Field(..., alias="createdAt")
    reply_suggestions: list[ReplySuggestion] = Field(
        default_factory=list, alias="replySuggestions"
    )

    model_config = {"populate_by_name": True}


class UnreadResponse(BaseModel):
    items: list[UnreadItem]
    total: int


class ReadEventsRequest(BaseModel):
    event_ids: list[str] = Field(..., alias="eventIds")

    model_config = {"populate_by_name": True}


class TimelinePeer(BaseModel):
    id: str
    nickname: str


class TimelineItem(BaseModel):
    event_id: str = Field(..., alias="eventId")
    interaction_code: str = Field(..., alias="interactionCode")
    interaction_name: str = Field(..., alias="interactionName")
    direction: str
    peer: TimelinePeer
    created_at: datetime = Field(..., alias="createdAt")
    read_at: datetime | None = Field(None, alias="readAt")

    model_config = {"populate_by_name": True}


class TimelineResponse(BaseModel):
    items: list[TimelineItem]
    next_cursor: str | None = Field(None, alias="nextCursor")
    has_more: bool = Field(False, alias="hasMore")

    model_config = {"populate_by_name": True}
