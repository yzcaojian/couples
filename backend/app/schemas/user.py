from datetime import date, datetime

from pydantic import BaseModel, Field


class DoNotDisturb(BaseModel):
    enabled: bool = False
    start: str = "23:00"
    end: str = "08:00"
    allow_call_break_through: bool = Field(False, alias="allowCallBreakThrough")

    model_config = {"populate_by_name": True}


class UserSettings(BaseModel):
    haptic_enabled: bool = Field(True, alias="hapticEnabled")
    sound_enabled: bool = Field(True, alias="soundEnabled")
    sound_volume: float = Field(0.8, alias="soundVolume")
    preview_before_send: bool = Field(True, alias="previewBeforeSend")
    default_interaction_code: str = Field("miss_you", alias="defaultInteractionCode")
    do_not_disturb: DoNotDisturb = Field(default_factory=DoNotDisturb, alias="doNotDisturb")
    history_retention_days: int = Field(90, alias="historyRetentionDays")
    show_daily_count: bool = Field(True, alias="showDailyCount")

    model_config = {"populate_by_name": True}


class WidgetConfig(BaseModel):
    small_code: str = Field("miss_you", alias="smallCode")
    medium_codes: list[str] = Field(
        default_factory=lambda: ["miss_you", "call", "good_night", "poke"],
        alias="mediumCodes",
    )
    quick_action_third_code: str = Field("cheer_up", alias="quickActionThirdCode")

    model_config = {"populate_by_name": True}


class PresetStatus(BaseModel):
    emoji: str
    text: str


class PartnerSummary(BaseModel):
    id: str
    nickname: str
    avatar_url: str | None = Field(None, alias="avatarUrl")
    preset_status: PresetStatus | None = Field(None, alias="presetStatus")
    online: bool = False
    last_active_at: datetime | None = Field(None, alias="lastActiveAt")

    model_config = {"populate_by_name": True}


class PairSummary(BaseModel):
    paired_at: datetime = Field(..., alias="pairedAt")
    anniversary: date | None = None
    days_together: int = Field(..., alias="daysTogether")

    model_config = {"populate_by_name": True}


class UserMeResponse(BaseModel):
    id: str
    phone: str
    nickname: str
    avatar_url: str | None = Field(None, alias="avatarUrl")
    birthday: date | None = None
    intimate_enabled: bool = Field(..., alias="intimateEnabled")
    partner_intimate_enabled: bool = Field(..., alias="partnerIntimateEnabled")
    intimate_available: bool = Field(..., alias="intimateAvailable")
    partner: PartnerSummary | None = None
    pair: PairSummary | None = None
    settings: UserSettings
    widget_config: WidgetConfig = Field(..., alias="widgetConfig")
    favorites: list[str] = Field(default_factory=list)
    blocked_interaction_codes: list[str] = Field(
        default_factory=list, alias="blockedInteractionCodes"
    )
    unread_count: int = Field(0, alias="unreadCount")
    widget_added: bool = Field(False, alias="widgetAdded")

    model_config = {"populate_by_name": True}


class UpdateProfileRequest(BaseModel):
    nickname: str | None = None
    avatar_url: str | None = Field(None, alias="avatarUrl")
    birthday: date | None = None

    model_config = {"populate_by_name": True}


class UpdatePresetStatusRequest(BaseModel):
    emoji: str
    text: str


class FavoritesRequest(BaseModel):
    codes: list[str]


class WidgetAddedRequest(BaseModel):
    added: bool = True


class PresenceRequest(BaseModel):
    online: bool = True


class IntimateEnableRequest(BaseModel):
    confirmed_adult: bool = Field(..., alias="confirmedAdult")

    model_config = {"populate_by_name": True}
