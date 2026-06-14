from collections.abc import AsyncGenerator

from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.core.config import get_settings
from app.db.base import Base

_engine = None
_async_session_factory: async_sessionmaker[AsyncSession] | None = None


def _get_engine():
    global _engine
    if _engine is None:
        settings = get_settings()
        connect_args = {}
        if settings.database_url.startswith("sqlite"):
            connect_args["check_same_thread"] = False
        _engine = create_async_engine(
            settings.database_url,
            echo=settings.debug,
            connect_args=connect_args,
        )
    return _engine


def get_engine():
    return _get_engine()


def _get_session_factory() -> async_sessionmaker[AsyncSession]:
    global _async_session_factory
    if _async_session_factory is None:
        _async_session_factory = async_sessionmaker(
            _get_engine(), class_=AsyncSession, expire_on_commit=False
        )
    return _async_session_factory


def reset_db_engine() -> None:
    """测试用：重置数据库引擎与 Session 工厂。"""
    global _engine, _async_session_factory
    _engine = None
    _async_session_factory = None


async def init_db() -> None:
    """SQLite 本地开发：自动建表并补齐新增列。"""
    settings = get_settings()
    if not settings.database_url.startswith("sqlite"):
        return
    from app.models import Device, InteractionEvent, Pair, User  # noqa: F401

    engine = _get_engine()
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
        await conn.run_sync(_ensure_sqlite_columns)


def _ensure_sqlite_columns(connection) -> None:
    from sqlalchemy import inspect, text

    inspector = inspect(connection)
    if not inspector.has_table("interaction_events"):
        return
    columns = {col["name"] for col in inspector.get_columns("interaction_events")}
    if "burst_count" not in columns:
        connection.execute(
            text(
                "ALTER TABLE interaction_events "
                "ADD COLUMN burst_count INTEGER NOT NULL DEFAULT 1"
            )
        )


async def get_db() -> AsyncGenerator[AsyncSession, None]:
    factory = _get_session_factory()
    async with factory() as session:
        try:
            yield session
            await session.commit()
        except Exception:
            await session.rollback()
            raise
