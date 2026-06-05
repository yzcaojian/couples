from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    app_name: str = "couples-api"
    env: str = "development"
    debug: bool = True
    host: str = "0.0.0.0"
    port: int = 8000

    database_url: str = "sqlite+aiosqlite:///./couples_dev.db"
    redis_url: str = "redis://localhost:6379/0"
    use_fake_redis: bool = True

    jwt_secret: str = "change-me"
    jwt_access_expire_minutes: int = 120
    jwt_refresh_expire_days: int = 30
    jwt_widget_expire_days: int = 30

    dev_sms_enabled: bool = True
    dev_sms_fixed_code: str = "123456"

    cors_origins: list[str] = ["*"]


@lru_cache
def get_settings() -> Settings:
    return Settings()
