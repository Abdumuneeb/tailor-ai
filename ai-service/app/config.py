from functools import lru_cache
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    ai_rate_limit_per_minute: int = 10
    max_upload_bytes: int = 6_000_000


@lru_cache
def get_settings() -> Settings:
    return Settings()

