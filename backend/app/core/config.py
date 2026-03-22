from pathlib import Path

from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    app_name: str = "EB-3 Visa Tracker API"
    app_version: str = "1.0.0"
    debug: bool = False

    database_url: str = "sqlite+aiosqlite:///data/visa_tracker.db"
    database_path: Path = Path("data/visa_tracker.db")

    scraper_interval_hours: int = 6
    scraper_enabled: bool = True

    # travel.state.gov base URL for visa bulletins
    visa_bulletin_base_url: str = "https://travel.state.gov/content/travel/en/legal/visa-law0/visa-bulletin.html"

    cors_origins: list[str] = ["*"]

    model_config = {"env_prefix": "VISA_TRACKER_", "env_file": ".env"}


settings = Settings()
