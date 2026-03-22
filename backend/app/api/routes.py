import logging
from datetime import date

import aiosqlite
from fastapi import APIRouter, Depends, HTTPException, Query

from app.core.config import settings
from app.core.database import get_db
from app.schemas.visa import (
    HealthResponse,
    HistoryResponse,
    LatestBulletinResponse,
    NewsItem,
    PredictionResponse,
    ScraperTriggerResponse,
)
from app.services.bulletin_service import BulletinService

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/api/v1", tags=["visa-bulletin"])


@router.get("/latest", response_model=LatestBulletinResponse)
async def get_latest(
    category: str = Query("EB3", description="Visa category"),
    db: aiosqlite.Connection = Depends(get_db),
):
    service = BulletinService(db)
    return await service.get_latest(category=category.upper())


@router.get("/history", response_model=HistoryResponse)
async def get_history(
    country: str = Query("VIETNAM", description="Country/chargeability area"),
    category: str = Query("EB3", description="Visa category"),
    db: aiosqlite.Connection = Depends(get_db),
):
    service = BulletinService(db)
    return await service.get_history(country=country.upper(), category=category.upper())


@router.get("/prediction", response_model=PredictionResponse)
async def get_prediction(
    priority_date: date = Query(..., description="Your priority date (YYYY-MM-DD)"),
    country: str = Query("VIETNAM", description="Country/chargeability area"),
    category: str = Query("EB3", description="Visa category"),
    db: aiosqlite.Connection = Depends(get_db),
):
    service = BulletinService(db)
    return await service.get_prediction(
        priority_date=priority_date,
        country=country.upper(),
        category=category.upper(),
    )


@router.get("/countries", response_model=list[str])
async def get_countries(db: aiosqlite.Connection = Depends(get_db)):
    service = BulletinService(db)
    return await service.get_countries()


@router.get("/categories", response_model=list[str])
async def get_categories(db: aiosqlite.Connection = Depends(get_db)):
    service = BulletinService(db)
    return await service.get_categories()


@router.get("/news", response_model=list[NewsItem])
async def get_news(
    limit: int = Query(20, ge=1, le=100),
    db: aiosqlite.Connection = Depends(get_db),
):
    service = BulletinService(db)
    return await service.get_news(limit=limit)


@router.post("/scraper/trigger", response_model=ScraperTriggerResponse)
async def trigger_scraper(db: aiosqlite.Connection = Depends(get_db)):
    from app.scraper.visa_bulletin_scraper import run_latest_scrape

    try:
        added = await run_latest_scrape(db)
        return {
            "status": "success",
            "message": f"Scrape completed. {added} new entries added.",
        }
    except Exception as e:
        logger.exception("Scraper trigger failed")
        raise HTTPException(status_code=500, detail=str(e))


health_router = APIRouter(tags=["health"])


@health_router.get("/health", response_model=HealthResponse)
async def health_check(db: aiosqlite.Connection = Depends(get_db)):
    service = BulletinService(db)
    total = await service.get_total_bulletins()
    return {
        "status": "healthy",
        "version": settings.app_version,
        "database": "connected",
        "total_bulletins": total,
    }
