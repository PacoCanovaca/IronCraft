from functools import lru_cache
from typing import Literal

from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_name: str = "IronCraft API"
    app_env: Literal["development", "test", "production"] = "development"

    database_url: str = "postgresql+asyncpg://ironcraft:ironcraft@localhost:5433/ironcraft"

    jwt_secret_key: str = "change-me-in-production-use-at-least-32-bytes"
    access_token_expire_minutes: int = 30
    refresh_token_expire_days: int = 14
    password_reset_expire_minutes: int = 30
    frontend_base_url: str = "http://localhost:8080"

    cors_origins: list[str] = ["http://localhost:8080", "http://127.0.0.1:8080"]

    cloudinary_cloud_name: str = ""
    cloudinary_api_key: str = ""
    cloudinary_api_secret: str = ""
    cloudinary_folder: str = "ironcraft/exercises"

    @field_validator("cors_origins")
    @classmethod
    def reject_wildcard_origin(cls, origins: list[str]) -> list[str]:
        if "*" in origins:
            raise ValueError("Wildcard '*' is not allowed in CORS_ORIGINS with credentials")
        return origins


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
