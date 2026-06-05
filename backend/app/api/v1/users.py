from fastapi import APIRouter

from app.core.deps import CurrentUser, DbSession
from app.schemas.common import ok
from app.schemas.user import (
    FavoritesRequest,
    IntimateEnableRequest,
    PresenceRequest,
    UpdatePresetStatusRequest,
    UpdateProfileRequest,
    UserSettings,
    WidgetAddedRequest,
    WidgetConfig,
)
from app.services.user_service import build_user_me

router = APIRouter()

PRESET_STATUSES = {
    ("🌙", "有点想你了"),
    ("☀️", "今天心情很好"),
    ("💼", "在忙哦"),
    ("😴", "想睡觉了"),
    ("🍜", "饿饿"),
    ("💪", "加油中"),
    ("🤗", "需要抱抱"),
    ("😤", "哼"),
    ("❤️", "爱你"),
    ("🎉", "超开心"),
}


@router.get("/me")
async def get_me(user: CurrentUser, db: DbSession):
    data = await build_user_me(db, user)
    return ok(data.model_dump(by_alias=True))


@router.patch("/me")
async def update_me(body: UpdateProfileRequest, user: CurrentUser, db: DbSession):
    if body.nickname is not None:
        user.nickname = body.nickname
    if body.avatar_url is not None:
        user.avatar_url = body.avatar_url
    if body.birthday is not None:
        user.birthday = body.birthday
    await db.flush()
    data = await build_user_me(db, user)
    return ok(data.model_dump(by_alias=True))


@router.patch("/me/settings")
async def update_settings(body: UserSettings, user: CurrentUser, db: DbSession):
    user.settings = body.model_dump(by_alias=False)
    await db.flush()
    return ok(body.model_dump(by_alias=True))


@router.put("/me/widget-config")
async def update_widget_config(body: WidgetConfig, user: CurrentUser, db: DbSession):
    if len(body.medium_codes) != 4:
        from app.core.exceptions import AppException, ErrorCode

        raise AppException(ErrorCode.BAD_REQUEST, message="中尺寸 Widget 需要 4 个互动")
    user.widget_config = body.model_dump(by_alias=False)
    await db.flush()
    return ok(body.model_dump(by_alias=True))


@router.put("/me/favorites")
async def update_favorites(body: FavoritesRequest, user: CurrentUser, db: DbSession):
    if len(body.codes) > 8:
        from app.core.exceptions import AppException, ErrorCode

        raise AppException(ErrorCode.BAD_REQUEST, message="收藏最多 8 个")
    user.favorites = body.codes
    await db.flush()
    return ok({"codes": body.codes})


@router.put("/me/preset-status")
async def update_preset_status(body: UpdatePresetStatusRequest, user: CurrentUser, db: DbSession):
    if (body.emoji, body.text) not in PRESET_STATUSES:
        from app.core.exceptions import AppException, ErrorCode

        raise AppException(ErrorCode.BAD_REQUEST, message="无效的预设状态")
    user.preset_status_emoji = body.emoji
    user.preset_status_text = body.text
    await db.flush()
    return ok(body.model_dump())


@router.post("/me/intimate/enable")
async def enable_intimate(body: IntimateEnableRequest, user: CurrentUser, db: DbSession):
    if not body.confirmed_adult:
        from app.core.exceptions import AppException, ErrorCode

        raise AppException(ErrorCode.BAD_REQUEST, message="需确认已满 18 岁")
    user.intimate_enabled = True
    await db.flush()
    return ok({"intimateEnabled": True})


@router.post("/me/intimate/disable")
async def disable_intimate(user: CurrentUser, db: DbSession):
    user.intimate_enabled = False
    await db.flush()
    return ok({"intimateEnabled": False})


@router.post("/me/presence")
async def update_presence(_: PresenceRequest, user: CurrentUser):
    # MVP: 在线态由 Redis TTL 维护，此处为桩
    return ok({"online": True, "userId": user.id})


@router.post("/me/widget-added")
async def widget_added(body: WidgetAddedRequest, user: CurrentUser, db: DbSession):
    user.widget_added = body.added
    await db.flush()
    return ok({"widgetAdded": body.added})
