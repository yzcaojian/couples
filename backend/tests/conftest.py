import os

# 必须在导入 app 之前设置，避免加载生产数据库配置
os.environ.setdefault("DATABASE_URL", "sqlite+aiosqlite:///:memory:")
os.environ.setdefault("JWT_SECRET", "test-jwt-secret-key-for-integration")
os.environ.setdefault("DEV_SMS_ENABLED", "true")
os.environ.setdefault("DEV_SMS_FIXED_CODE", "123456")
os.environ.setdefault("DEBUG", "false")

import pytest
import pytest_asyncio
import fakeredis.aioredis
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine
from sqlalchemy.pool import StaticPool

from app.core.config import get_settings
from app.core.redis import redis_dependency
from app.db.base import Base
from app.db.session import get_db, reset_db_engine
from app.main import create_app
from app.models import Device, InteractionEvent, Pair, User  # noqa: F401


@pytest.fixture(scope="session", autouse=True)
def _configure_test_env():
    get_settings.cache_clear()
    reset_db_engine()
    yield
    get_settings.cache_clear()
    reset_db_engine()


@pytest_asyncio.fixture
async def fake_redis():
    redis = fakeredis.aioredis.FakeRedis(decode_responses=True)
    yield redis
    await redis.aclose()


@pytest_asyncio.fixture
async def test_engine():
    engine = create_async_engine(
        "sqlite+aiosqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    yield engine
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.drop_all)
    await engine.dispose()


@pytest_asyncio.fixture
async def session_factory(test_engine):
    return async_sessionmaker(test_engine, class_=AsyncSession, expire_on_commit=False)


@pytest_asyncio.fixture
async def app(session_factory, fake_redis):
    application = create_app()

    async def override_get_db():
        async with session_factory() as session:
            try:
                yield session
                await session.commit()
            except Exception:
                await session.rollback()
                raise

    async def override_redis():
        yield fake_redis

    application.dependency_overrides[get_db] = override_get_db
    application.dependency_overrides[redis_dependency] = override_redis
    yield application
    application.dependency_overrides.clear()


@pytest_asyncio.fixture
async def client(app):
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as ac:
        yield ac
