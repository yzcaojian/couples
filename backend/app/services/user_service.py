from datetime import date, datetime, timezone

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.core.ids import new_id
from app.models import InteractionEvent, Pair, User
from app.schemas.user import (
    PartnerSummary,
    PairSummary,
    PresetStatus,
    UserMeResponse,
    UserSettings,
    WidgetConfig,
)


def _mask_phone(phone: str) -> str:
    return f"{phone[:3]}****{phone[-4:]}"


def _default_settings() -> dict:
    return UserSettings().model_dump(by_alias=False)


def _default_widget_config() -> dict:
    return WidgetConfig().model_dump(by_alias=False)


async def get_user_by_id(db: AsyncSession, user_id: str) -> User | None:
    result = await db.execute(
        select(User).where(User.id == user_id).options(selectinload(User.partner))
    )
    return result.scalar_one_or_none()


async def get_user_by_phone(db: AsyncSession, phone: str) -> User | None:
    result = await db.execute(select(User).where(User.phone == phone, User.deleted_at.is_(None)))
    return result.scalar_one_or_none()


async def create_user(db: AsyncSession, phone: str) -> User:
    user = User(
        id=new_id("u"),
        phone=phone,
        nickname=f"用户{phone[-4:]}",
        settings=_default_settings(),
        widget_config=_default_widget_config(),
        favorites=["miss_you", "good_night", "call", "poke"],
    )
    db.add(user)
    await db.flush()
    return user


async def count_unread(db: AsyncSession, user_id: str) -> int:
    result = await db.execute(
        select(func.count())
        .select_from(InteractionEvent)
        .where(
            InteractionEvent.receiver_id == user_id,
            InteractionEvent.read_at.is_(None),
            InteractionEvent.suppressed.is_(False),
        )
    )
    return int(result.scalar_one())


async def get_pair_for_user(db: AsyncSession, user: User) -> Pair | None:
    if not user.partner_id:
        return None
    result = await db.execute(
        select(Pair).where(
            (Pair.user_a_id == user.id) | (Pair.user_b_id == user.id)
        )
    )
    return result.scalar_one_or_none()


async def build_user_me(db: AsyncSession, user: User) -> UserMeResponse:
    partner_user = user.partner
    partner_intimate = bool(partner_user and partner_user.intimate_enabled)
    intimate_available = user.intimate_enabled and partner_intimate

    partner_summary = None
    pair_summary = None
    if partner_user:
        partner_summary = PartnerSummary(
            id=partner_user.id,
            nickname=partner_user.nickname,
            avatar_url=partner_user.avatar_url,
            preset_status=(
                PresetStatus(
                    emoji=partner_user.preset_status_emoji or "🌙",
                    text=partner_user.preset_status_text or "有点想你了",
                )
                if partner_user.preset_status_emoji
                else None
            ),
            online=False,
            last_active_at=None,
        )
        pair = await get_pair_for_user(db, user)
        if pair:
            days = (datetime.now(timezone.utc).date() - pair.paired_at.date()).days + 1
            pair_summary = PairSummary(
                paired_at=pair.paired_at,
                anniversary=pair.anniversary,
                days_together=max(days, 1),
            )

    settings_data = user.settings or _default_settings()
    widget_data = user.widget_config or _default_widget_config()

    return UserMeResponse(
        id=user.id,
        phone=_mask_phone(user.phone),
        nickname=user.nickname,
        avatar_url=user.avatar_url,
        birthday=user.birthday,
        intimate_enabled=user.intimate_enabled,
        partner_intimate_enabled=partner_intimate,
        intimate_available=intimate_available,
        partner=partner_summary,
        pair=pair_summary,
        settings=UserSettings.model_validate(settings_data),
        widget_config=WidgetConfig.model_validate(widget_data),
        favorites=user.favorites or [],
        blocked_interaction_codes=user.blocked_codes or [],
        unread_count=await count_unread(db, user.id),
        widget_added=user.widget_added,
    )
