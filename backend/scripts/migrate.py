"""
Run the full historical migration by scraping travel.state.gov.

Usage:
    python scripts/migrate.py
"""

import asyncio
import logging
import sys
from pathlib import Path

import aiosqlite

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from app.core.config import settings
from app.core.database import init_db
from app.scraper.visa_bulletin_scraper import run_full_migration

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
logger = logging.getLogger(__name__)


async def main():
    logger.info("Initializing database...")
    await init_db()

    logger.info("Starting full historical migration...")
    async with aiosqlite.connect(settings.database_path) as db:
        db.row_factory = aiosqlite.Row
        total = await run_full_migration(db)
        logger.info("Migration complete! Total entries added: %d", total)


if __name__ == "__main__":
    asyncio.run(main())
