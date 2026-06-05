from pydantic import BaseModel, Field


class SendSmsRequest(BaseModel):
    phone: str = Field(..., min_length=11, max_length=11, pattern=r"^1\d{10}$")
    scene: str = "login"


class SendSmsResponse(BaseModel):
    expire_in: int = Field(..., alias="expireIn")
    retry_after: int = Field(..., alias="retryAfter")

    model_config = {"populate_by_name": True}


class DeviceInfo(BaseModel):
    device_id: str = Field(..., alias="deviceId")
    platform: str
    model: str | None = None
    push_token: str | None = Field(None, alias="pushToken")

    model_config = {"populate_by_name": True}


class LoginRequest(BaseModel):
    phone: str = Field(..., min_length=11, max_length=11)
    code: str = Field(..., min_length=4, max_length=8)
    device: DeviceInfo | None = None


class UserBrief(BaseModel):
    id: str
    phone: str
    nickname: str
    avatar_url: str | None = Field(None, alias="avatarUrl")
    partner_id: str | None = Field(None, alias="partnerId")
    intimate_enabled: bool = Field(False, alias="intimateEnabled")
    onboarding_done: bool = Field(False, alias="onboardingDone")

    model_config = {"populate_by_name": True}


class LoginResponse(BaseModel):
    access_token: str = Field(..., alias="accessToken")
    refresh_token: str = Field(..., alias="refreshToken")
    expires_in: int = Field(..., alias="expiresIn")
    is_new_user: bool = Field(..., alias="isNewUser")
    user: UserBrief

    model_config = {"populate_by_name": True}


class RefreshTokenRequest(BaseModel):
    refresh_token: str = Field(..., alias="refreshToken")

    model_config = {"populate_by_name": True}


class TokenResponse(BaseModel):
    access_token: str = Field(..., alias="accessToken")
    refresh_token: str = Field(..., alias="refreshToken")
    expires_in: int = Field(..., alias="expiresIn")

    model_config = {"populate_by_name": True}


class LogoutRequest(BaseModel):
    device_id: str = Field(..., alias="deviceId")

    model_config = {"populate_by_name": True}


class WidgetTokenRequest(BaseModel):
    device_id: str = Field(..., alias="deviceId")

    model_config = {"populate_by_name": True}


class WidgetTokenResponse(BaseModel):
    widget_token: str = Field(..., alias="widgetToken")
    expires_in: int = Field(..., alias="expiresIn")

    model_config = {"populate_by_name": True}
