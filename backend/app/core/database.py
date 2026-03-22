import aiosqlite

from app.core.config import settings

DB_PATH = settings.database_path


async def get_db() -> aiosqlite.Connection:
    db = await aiosqlite.connect(DB_PATH)
    db.row_factory = aiosqlite.Row
    try:
        yield db
    finally:
        await db.close()


async def init_db():
    """Create tables if they don't exist."""
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)

    async with aiosqlite.connect(DB_PATH) as db:
        await db.executescript(
            """
            CREATE TABLE IF NOT EXISTS visa_bulletins (
                id              INTEGER PRIMARY KEY AUTOINCREMENT,
                year            INTEGER NOT NULL,
                month           INTEGER NOT NULL,
                visa_category   TEXT NOT NULL,
                country         TEXT NOT NULL,
                table_a_date    TEXT,
                table_b_date    TEXT,
                bulletin_url    TEXT,
                created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                UNIQUE(year, month, visa_category, country)
            );

            CREATE TABLE IF NOT EXISTS scraper_logs (
                id              INTEGER PRIMARY KEY AUTOINCREMENT,
                run_at          TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                status          TEXT NOT NULL,
                bulletins_added INTEGER DEFAULT 0,
                error_message   TEXT,
                duration_ms     INTEGER
            );

            CREATE TABLE IF NOT EXISTS news (
                id              INTEGER PRIMARY KEY AUTOINCREMENT,
                title           TEXT NOT NULL,
                body            TEXT NOT NULL,
                bulletin_year   INTEGER,
                bulletin_month  INTEGER,
                published_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            );

            CREATE INDEX IF NOT EXISTS idx_bulletins_category_country
                ON visa_bulletins(visa_category, country);

            CREATE INDEX IF NOT EXISTS idx_bulletins_year_month
                ON visa_bulletins(year, month);
            """
        )
        await db.commit()
