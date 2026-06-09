from functools import lru_cache
from pathlib import Path

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "DUFUTH SmartCare API"
    environment: str = "development"
    api_v1_prefix: str = "/api/v1"
    firebase_project_id: str | None = None
    firebase_credentials_json: str | None = None
    firebase_credentials_path: Path | None = None
    firebase_clock_skew_seconds: int = 60
    allow_test_auth: bool = False
    response_compression_minimum_size: int = 500
    content_cache_max_age_seconds: int = 300
    reference_cache_max_age_seconds: int = 120
    public_rate_limit_requests: int = 240
    public_rate_limit_window_seconds: int = 60
    auth_rate_limit_requests: int = 120
    auth_rate_limit_window_seconds: int = 60
    notification_retry_attempts: int = 3
    notification_retry_base_delay_seconds: float = 0.2

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        populate_by_name=True,
    )


@lru_cache
def get_settings() -> Settings:
    return Settings()
