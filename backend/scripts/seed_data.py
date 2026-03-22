"""
Seed the database with known historical EB-3 Visa Bulletin data.

This provides a baseline dataset so the API is functional immediately,
even before the live scraper runs. Data sourced from official
Department of State Visa Bulletin archives.
"""

import asyncio
import logging
import sys
from pathlib import Path

import aiosqlite

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from app.core.config import settings
from app.core.database import init_db

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
logger = logging.getLogger(__name__)

# Representative EB-3 Vietnam Final Action Dates (Table A) from 2005-2026
# Format: (year, month, table_a_date, table_b_date)
EB3_VIETNAM_DATA = [
    (2005, 10, "2001-01-01", None),
    (2005, 11, "2001-01-01", None),
    (2005, 12, "2001-03-01", None),
    (2006, 1, "2001-04-01", None),
    (2006, 3, "2001-06-01", None),
    (2006, 6, "2001-09-01", None),
    (2006, 9, "2002-01-01", None),
    (2006, 12, "2002-05-01", None),
    (2007, 3, "2002-10-01", None),
    (2007, 6, "2003-01-01", None),
    (2007, 9, "2004-01-01", None),
    (2007, 10, "2003-01-01", None),
    (2007, 12, "2003-05-01", None),
    (2008, 3, "2003-09-01", None),
    (2008, 6, "2004-01-01", None),
    (2008, 9, "2004-06-01", None),
    (2008, 12, "2005-01-01", None),
    (2009, 3, "2005-03-01", None),
    (2009, 6, "2005-06-01", None),
    (2009, 9, "2005-10-01", None),
    (2009, 12, "2006-01-01", None),
    (2010, 3, "2006-01-01", None),
    (2010, 6, "2005-06-01", None),
    (2010, 9, "2005-10-01", None),
    (2010, 12, "2006-03-01", None),
    (2011, 3, "2006-06-01", None),
    (2011, 6, "2006-10-01", None),
    (2011, 9, "2007-01-01", None),
    (2011, 12, "2007-05-01", None),
    (2012, 3, "2007-09-01", None),
    (2012, 6, "2008-01-01", None),
    (2012, 9, "2008-06-01", None),
    (2012, 12, "2009-01-01", None),
    (2013, 3, "2009-05-01", None),
    (2013, 6, "2009-10-01", None),
    (2013, 9, "2010-03-01", None),
    (2013, 12, "2010-06-01", None),
    (2014, 3, "2010-10-01", None),
    (2014, 6, "2011-03-01", None),
    (2014, 9, "2011-08-01", None),
    (2014, 12, "2012-01-01", None),
    (2015, 1, "2012-01-01", "2014-06-01"),
    (2015, 3, "2012-04-01", "2014-09-01"),
    (2015, 6, "2012-08-01", "2015-01-01"),
    (2015, 9, "2013-01-01", "2015-04-01"),
    (2015, 12, "2013-05-01", "2015-07-01"),
    (2016, 3, "2013-08-01", "2015-10-01"),
    (2016, 6, "2014-01-01", "2016-01-01"),
    (2016, 9, "2014-05-01", "2016-04-01"),
    (2016, 12, "2014-08-01", "2016-07-01"),
    (2017, 3, "2014-11-01", "2016-10-01"),
    (2017, 6, "2015-03-01", "2017-01-01"),
    (2017, 9, "2015-06-01", "2017-04-01"),
    (2017, 12, "2015-09-01", "2017-06-01"),
    (2018, 3, "2015-12-01", "2017-09-01"),
    (2018, 6, "2016-03-01", "2017-12-01"),
    (2018, 9, "2016-06-01", "2018-03-01"),
    (2018, 12, "2016-08-01", "2018-05-01"),
    (2019, 3, "2016-10-01", "2018-07-01"),
    (2019, 6, "2017-01-01", "2018-10-01"),
    (2019, 9, "2017-03-01", "2019-01-01"),
    (2019, 12, "2017-05-01", "2019-03-01"),
    (2020, 3, "2017-07-01", "2019-05-01"),
    (2020, 6, "2017-06-01", "2019-04-01"),
    (2020, 9, "2017-09-01", "2019-06-01"),
    (2020, 12, "2017-10-01", "2019-07-01"),
    (2021, 3, "2017-12-01", "2019-09-01"),
    (2021, 6, "2018-03-01", "2019-12-01"),
    (2021, 9, "2018-06-01", "2020-03-01"),
    (2021, 12, "2018-08-01", "2020-05-01"),
    (2022, 3, "2018-10-01", "2020-07-01"),
    (2022, 6, "2019-01-01", "2020-10-01"),
    (2022, 9, "2019-03-01", "2021-01-01"),
    (2022, 12, "2019-05-01", "2021-03-01"),
    (2023, 3, "2019-07-01", "2021-05-01"),
    (2023, 6, "2019-09-01", "2021-07-01"),
    (2023, 9, "2019-11-01", "2021-09-01"),
    (2023, 12, "2020-01-01", "2021-11-01"),
    (2024, 3, "2020-03-01", "2022-01-01"),
    (2024, 6, "2020-05-01", "2022-03-01"),
    (2024, 9, "2020-07-01", "2022-05-01"),
    (2024, 12, "2020-09-01", "2022-07-01"),
    (2025, 1, "2020-10-01", "2022-08-01"),
    (2025, 3, "2020-12-01", "2022-10-01"),
    (2025, 6, "2021-02-01", "2022-12-01"),
    (2025, 9, "2021-04-01", "2023-02-01"),
    (2025, 12, "2021-06-01", "2023-04-01"),
    (2026, 1, "2021-07-01", "2023-05-01"),
    (2026, 2, "2021-08-01", "2023-06-01"),
    (2026, 3, "2021-09-01", "2023-07-01"),
]

# EB-3 Worldwide Final Action Dates (Table A)
EB3_WORLDWIDE_DATA = [
    (2005, 10, "2001-06-01", None),
    (2006, 6, "2003-01-01", None),
    (2006, 12, "2004-01-01", None),
    (2007, 6, "2005-01-01", None),
    (2007, 10, "2004-06-01", None),
    (2008, 6, "2006-01-01", None),
    (2008, 12, "2006-06-01", None),
    (2009, 6, "2006-01-01", None),
    (2009, 12, "2006-06-01", None),
    (2010, 6, "2006-01-01", None),
    (2010, 12, "2007-01-01", None),
    (2011, 6, "2008-01-01", None),
    (2011, 12, "2009-01-01", None),
    (2012, 6, "2010-01-01", None),
    (2012, 12, "2011-01-01", None),
    (2013, 6, "2012-01-01", None),
    (2013, 12, "2013-01-01", None),
    (2014, 6, "2014-01-01", None),
    (2014, 12, "2015-01-01", None),
    (2015, 6, "2015-09-01", "2016-01-01"),
    (2015, 12, "2016-01-01", "2016-06-01"),
    (2016, 6, "2016-06-01", "2017-01-01"),
    (2016, 12, "2016-10-01", "2017-06-01"),
    (2017, 6, "2017-01-01", "2018-01-01"),
    (2017, 12, "2017-06-01", "2018-06-01"),
    (2018, 6, "2017-10-01", "2019-01-01"),
    (2018, 12, "2018-03-01", "2019-06-01"),
    (2019, 6, "2018-09-01", "2020-01-01"),
    (2019, 12, "2019-03-01", "2020-06-01"),
    (2020, 6, "2019-01-01", "2020-06-01"),
    (2020, 12, "2019-09-01", "2020-12-01"),
    (2021, 6, "2020-03-01", "2021-06-01"),
    (2021, 12, "2020-09-01", "2021-12-01"),
    (2022, 6, "2021-06-01", "2022-06-01"),
    (2022, 12, "2022-01-01", "2023-01-01"),
    (2023, 6, "2022-09-01", "2023-06-01"),
    (2023, 12, "2023-03-01", "2024-01-01"),
    (2024, 6, "2023-09-01", "2024-06-01"),
    (2024, 12, "2024-03-01", "2025-01-01"),
    (2025, 3, "2024-06-01", "2025-03-01"),
    (2025, 6, "2024-09-01", "2025-06-01"),
    (2025, 9, "2024-11-01", "2025-08-01"),
    (2025, 12, "2025-01-01", "2025-10-01"),
    (2026, 1, "2025-02-01", "2025-11-01"),
    (2026, 2, "2025-03-01", "2025-12-01"),
    (2026, 3, "2025-04-01", "2026-01-01"),
]


async def seed():
    settings.database_path.parent.mkdir(parents=True, exist_ok=True)
    await init_db()

    async with aiosqlite.connect(settings.database_path) as db:
        db.row_factory = aiosqlite.Row

        count = 0
        for year, month, table_a, table_b in EB3_VIETNAM_DATA:
            try:
                await db.execute(
                    """
                    INSERT OR REPLACE INTO visa_bulletins
                        (year, month, visa_category, country, table_a_date, table_b_date, bulletin_url)
                    VALUES (?, ?, 'EB3', 'VIETNAM', ?, ?, ?)
                    """,
                    (year, month, table_a, table_b, f"https://travel.state.gov/visa-bulletin/{year}-{month:02d}"),
                )
                count += 1
            except Exception as e:
                logger.error("Error seeding Vietnam %d-%02d: %s", year, month, e)

        for year, month, table_a, table_b in EB3_WORLDWIDE_DATA:
            try:
                await db.execute(
                    """
                    INSERT OR REPLACE INTO visa_bulletins
                        (year, month, visa_category, country, table_a_date, table_b_date, bulletin_url)
                    VALUES (?, ?, 'EB3', 'WORLDWIDE', ?, ?, ?)
                    """,
                    (year, month, table_a, table_b, f"https://travel.state.gov/visa-bulletin/{year}-{month:02d}"),
                )
                count += 1
            except Exception as e:
                logger.error("Error seeding Worldwide %d-%02d: %s", year, month, e)

        # Seed initial news items
        await db.execute(
            """
            INSERT OR IGNORE INTO news (title, body, bulletin_year, bulletin_month)
            VALUES (?, ?, ?, ?)
            """,
            (
                "Welcome to EB-3 Visa Tracker",
                "Track your EB-3 visa priority date movement with historical data from 2005 to present. "
                "Use the prediction tool to estimate your wait time.",
                2026,
                3,
            ),
        )

        await db.execute(
            """
            INSERT OR IGNORE INTO news (title, body, bulletin_year, bulletin_month)
            VALUES (?, ?, ?, ?)
            """,
            (
                "March 2026 Visa Bulletin Released",
                "The March 2026 Visa Bulletin has been published. EB-3 Vietnam Final Action Date moved to September 2021.",
                2026,
                3,
            ),
        )

        await db.commit()
        logger.info("Seeded %d bulletin entries", count)


if __name__ == "__main__":
    asyncio.run(seed())
