import logging
from contextlib import asynccontextmanager

from apscheduler.schedulers.asyncio import AsyncIOScheduler
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.routes import health_router, router
from app.core.config import settings
from app.core.database import init_db

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)

scheduler = AsyncIOScheduler()


async def scheduled_scrape():
    """Background job: check for new visa bulletins."""
    import aiosqlite

    from app.scraper.visa_bulletin_scraper import run_latest_scrape

    logger.info("Running scheduled scrape...")
    try:
        async with aiosqlite.connect(settings.database_path) as db:
            db.row_factory = aiosqlite.Row
            added = await run_latest_scrape(db)
            logger.info("Scheduled scrape complete: %d new entries", added)
    except Exception:
        logger.exception("Scheduled scrape failed")


@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info("Starting %s v%s", settings.app_name, settings.app_version)
    await init_db()

    if settings.scraper_enabled:
        scheduler.add_job(
            scheduled_scrape,
            "interval",
            hours=settings.scraper_interval_hours,
            id="visa_bulletin_scraper",
            replace_existing=True,
        )
        scheduler.start()
        logger.info("Scraper scheduler started (every %dh)", settings.scraper_interval_hours)

    yield

    if scheduler.running:
        scheduler.shutdown()
        logger.info("Scheduler shut down")


app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
    description="Track US Visa Bulletin movements for EB-3 applicants with historical data, charts, and predictions.",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(router)
app.include_router(health_router)
