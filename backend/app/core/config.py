from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "Fitting API"
    database_url: str = "sqlite:///./fitting.db"
    ai_service_url: str = "http://localhost:8001"
    ai_service_timeout_seconds: float = 30
    auth_mode: str = "development"
    jwt_secret: str = "change-me-in-production"
    cors_origins: str = "*"
    upload_dir: str = "./uploads"
    public_base_url: str = "http://localhost:8000"
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    @property
    def cors_origin_list(self) -> list[str]:
        return [item.strip() for item in self.cors_origins.split(",")]


@lru_cache
def get_settings() -> Settings:
    return Settings()
