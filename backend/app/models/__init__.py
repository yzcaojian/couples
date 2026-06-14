from datetime import date, datetime

from sqlalchemy import Boolean, Date, DateTime, ForeignKey, Integer, String, Text, func
from sqlalchemy import JSON
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base


class User(Base):
    __tablename__ = "users"

    id: Mapped[str] = mapped_column(String(32), primary_key=True)
    phone: Mapped[str] = mapped_column(String(20), unique=True, index=True)
    nickname: Mapped[str] = mapped_column(String(64))
    avatar_url: Mapped[str | None] = mapped_column(String(512), nullable=True)
    birthday: Mapped[date | None] = mapped_column(Date, nullable=True)
    partner_id: Mapped[str | None] = mapped_column(
        String(32), ForeignKey("users.id"), unique=True, nullable=True
    )
    intimate_enabled: Mapped[bool] = mapped_column(Boolean, default=False)
    preset_status_emoji: Mapped[str | None] = mapped_column(String(16), nullable=True)
    preset_status_text: Mapped[str | None] = mapped_column(String(64), nullable=True)
    settings: Mapped[dict] = mapped_column(JSON, default=dict)
    widget_config: Mapped[dict] = mapped_column(JSON, default=dict)
    favorites: Mapped[list] = mapped_column(JSON, default=list)
    blocked_codes: Mapped[list] = mapped_column(JSON, default=list)
    widget_added: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    partner: Mapped["User | None"] = relationship(
        "User", remote_side=[id], foreign_keys=[partner_id], uselist=False
    )


class Pair(Base):
    __tablename__ = "pairs"

    id: Mapped[str] = mapped_column(String(32), primary_key=True)
    user_a_id: Mapped[str] = mapped_column(String(32), ForeignKey("users.id"), index=True)
    user_b_id: Mapped[str] = mapped_column(String(32), ForeignKey("users.id"), index=True)
    paired_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    anniversary: Mapped[date | None] = mapped_column(Date, nullable=True)
    unbind_status: Mapped[str | None] = mapped_column(String(32), nullable=True)
    unbind_requested_by: Mapped[str | None] = mapped_column(String(32), nullable=True)
    unbind_requested_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)


class InteractionEvent(Base):
    __tablename__ = "interaction_events"

    id: Mapped[str] = mapped_column(String(32), primary_key=True)
    pair_id: Mapped[str] = mapped_column(String(32), ForeignKey("pairs.id"), index=True)
    sender_id: Mapped[str] = mapped_column(String(32), ForeignKey("users.id"), index=True)
    receiver_id: Mapped[str] = mapped_column(String(32), ForeignKey("users.id"), index=True)
    interaction_code: Mapped[str] = mapped_column(String(64), index=True)
    burst_count: Mapped[int] = mapped_column(Integer, default=1)
    source: Mapped[str] = mapped_column(String(32), default="app")
    in_reply_to_id: Mapped[str | None] = mapped_column(String(32), nullable=True)
    read_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    suppressed: Mapped[bool] = mapped_column(Boolean, default=False)
    idempotency_key: Mapped[str | None] = mapped_column(String(64), unique=True, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class Device(Base):
    __tablename__ = "devices"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    user_id: Mapped[str] = mapped_column(String(32), ForeignKey("users.id"), index=True)
    device_id: Mapped[str] = mapped_column(String(64), index=True)
    platform: Mapped[str] = mapped_column(String(32))
    push_token: Mapped[str | None] = mapped_column(Text, nullable=True)
    push_channel: Mapped[str | None] = mapped_column(String(32), nullable=True)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )
