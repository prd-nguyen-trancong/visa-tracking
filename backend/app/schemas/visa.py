from datetime import date, datetime

from pydantic import BaseModel


class VisaBulletinEntry(BaseModel):
    id: int
    year: int
    month: int
    visa_category: str
    country: str
    table_a_date: str | None
    table_b_date: str | None
    bulletin_url: str | None
    created_at: datetime | None = None
    updated_at: datetime | None = None


class LatestBulletinResponse(BaseModel):
    bulletin_date: str
    data: list[VisaBulletinEntry]


class HistoryResponse(BaseModel):
    country: str
    category: str
    total_records: int
    data: list[VisaBulletinEntry]


class PredictionRequest(BaseModel):
    priority_date: date
    country: str = "VIETNAM"
    category: str = "EB3"


class PredictionResponse(BaseModel):
    priority_date: str
    country: str
    current_table_a_date: str | None
    backlog_distance_days: int | None
    avg_monthly_movement_days: float | None
    estimated_months: float | None
    estimated_current_date: str | None
    disclaimer: str
    methodology: str


class NewsItem(BaseModel):
    id: int
    title: str
    body: str
    bulletin_year: int | None
    bulletin_month: int | None
    published_at: datetime | None = None


class ScraperTriggerResponse(BaseModel):
    status: str
    message: str


class HealthResponse(BaseModel):
    status: str
    version: str
    database: str
    total_bulletins: int
