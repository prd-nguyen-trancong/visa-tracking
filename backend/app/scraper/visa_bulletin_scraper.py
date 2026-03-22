"""
Scraper for US Department of State Visa Bulletin data.

Handles historical data from 2005 to present, accounting for multiple
HTML format changes over the years.
"""

import logging
import re
import time
from calendar import month_name
from datetime import date, datetime

import aiosqlite
import httpx
from bs4 import BeautifulSoup

logger = logging.getLogger(__name__)

MONTH_MAP = {name.upper(): i for i, name in enumerate(month_name) if i}
MONTH_MAP.update({name[:3].upper(): i for i, name in enumerate(month_name) if i})

COUNTRIES_OF_INTEREST = {
    "VIETNAM": ["VIETNAM", "VIET NAM"],
    "WORLDWIDE": ["ALL CHARGEABILITY AREAS", "ALL CHARGEABILITY", "WORLDWIDE", "ALL OTHER"],
    "CHINA": ["CHINA", "CHINA-MAINLAND BORN", "CHINA - MAINLAND BORN"],
    "INDIA": ["INDIA"],
    "MEXICO": ["MEXICO"],
    "PHILIPPINES": ["PHILIPPINES"],
}

VISA_BULLETIN_ARCHIVE_URL = (
    "https://travel.state.gov/content/travel/en/legal/visa-law0/visa-bulletin/{year}/visa-bulletin-for-{month}-{year}.html"
)

FISCAL_YEAR_ARCHIVE_URL = (
    "https://travel.state.gov/content/travel/en/legal/visa-law0/visa-bulletin/{year}.html"
)


def parse_visa_date(text: str) -> str | None:
    """Parse various date formats found in visa bulletins into ISO format."""
    if not text:
        return None

    text = text.strip().upper()

    if text in ("C", "CURRENT"):
        return "C"
    if text in ("U", "UNAVAILABLE"):
        return "U"

    # Format: 01JAN05, 15MAR20, etc.
    match = re.match(r"(\d{2})([A-Z]{3})(\d{2,4})", text)
    if match:
        day, mon_str, year_str = match.groups()
        month_num = MONTH_MAP.get(mon_str)
        if month_num:
            year = int(year_str)
            if year < 100:
                year += 2000 if year < 50 else 1900
            try:
                return date(year, month_num, int(day)).isoformat()
            except ValueError:
                pass

    # Format: January 1, 2020 or Jan 1, 2020
    match = re.match(r"([A-Z]+)\s+(\d{1,2}),?\s+(\d{4})", text)
    if match:
        mon_str, day, year_str = match.groups()
        month_num = MONTH_MAP.get(mon_str[:3])
        if month_num:
            try:
                return date(int(year_str), month_num, int(day)).isoformat()
            except ValueError:
                pass

    # Format: 1-Jan-2020
    match = re.match(r"(\d{1,2})-([A-Z]{3})-(\d{2,4})", text)
    if match:
        day, mon_str, year_str = match.groups()
        month_num = MONTH_MAP.get(mon_str)
        if month_num:
            year = int(year_str)
            if year < 100:
                year += 2000 if year < 50 else 1900
            try:
                return date(year, month_num, int(day)).isoformat()
            except ValueError:
                pass

    logger.warning("Could not parse visa date: %s", text)
    return None


def _normalize_country(raw: str) -> str | None:
    """Map raw country text from bulletin tables to our normalized names."""
    raw_upper = raw.strip().upper()
    for normalized, variants in COUNTRIES_OF_INTEREST.items():
        for variant in variants:
            if variant in raw_upper:
                return normalized
    return None


def _find_eb3_table(soup: BeautifulSoup, table_type: str = "A") -> list[dict] | None:
    """
    Find the EB-3 row in the employment-based table.
    table_type: 'A' for Final Action Dates, 'B' for Dates for Filing.
    """
    results = []

    tables = soup.find_all("table")
    for table in tables:
        header_text = ""
        prev = table.find_previous(["h2", "h3", "h4", "p", "strong", "b"])
        if prev:
            header_text = prev.get_text(strip=True).upper()

        is_employment = "EMPLOYMENT" in header_text
        is_table_a = table_type == "A" and ("FINAL ACTION" in header_text or "ACTION DATE" in header_text)
        is_table_b = table_type == "B" and ("FILING" in header_text or "DATES FOR FILING" in header_text)

        if not is_employment and not is_table_a and not is_table_b:
            text_in_table = table.get_text(strip=True).upper()
            if "EMPLOYMENT" not in text_in_table:
                continue

        rows = table.find_all("tr")
        if len(rows) < 2:
            continue

        header_row = rows[0]
        headers = [th.get_text(strip=True).upper() for th in header_row.find_all(["th", "td"])]

        if not headers:
            continue

        country_indices = {}
        for idx, h in enumerate(headers):
            normalized = _normalize_country(h)
            if normalized:
                country_indices[normalized] = idx

        if not country_indices:
            continue

        for row in rows[1:]:
            cells = row.find_all(["td", "th"])
            if not cells:
                continue

            first_cell = cells[0].get_text(strip=True).upper()
            is_eb3 = any(marker in first_cell for marker in ["3RD", "EB-3", "EB3", "E3", "3 RD"])

            if is_eb3:
                for country, col_idx in country_indices.items():
                    if col_idx < len(cells):
                        raw_date = cells[col_idx].get_text(strip=True)
                        parsed = parse_visa_date(raw_date)
                        if parsed:
                            results.append({"country": country, "date": parsed})

    return results if results else None


async def scrape_bulletin(year: int, month: int, client: httpx.AsyncClient) -> list[dict]:
    """Scrape a single visa bulletin page and return extracted EB-3 data."""
    month_name_lower = month_name[month].lower()
    url = VISA_BULLETIN_ARCHIVE_URL.format(year=year, month=month_name_lower)

    try:
        resp = await client.get(url, follow_redirects=True, timeout=30.0)
        if resp.status_code == 404:
            alt_url = url.replace(f"visa-bulletin-for-{month_name_lower}", f"visa-bulletin-{month_name_lower}")
            resp = await client.get(alt_url, follow_redirects=True, timeout=30.0)
        if resp.status_code != 200:
            logger.warning("Failed to fetch bulletin %d-%02d: HTTP %d", year, month, resp.status_code)
            return []
    except httpx.HTTPError as e:
        logger.error("HTTP error fetching bulletin %d-%02d: %s", year, month, e)
        return []

    soup = BeautifulSoup(resp.text, "lxml")
    entries = []

    for table_type in ("A", "B"):
        results = _find_eb3_table(soup, table_type)
        if results:
            for r in results:
                date_key = f"table_{table_type.lower()}_date"
                existing = next(
                    (e for e in entries if e["country"] == r["country"]),
                    None,
                )
                if existing:
                    existing[date_key] = r["date"]
                else:
                    entry = {
                        "year": year,
                        "month": month,
                        "visa_category": "EB3",
                        "country": r["country"],
                        "table_a_date": None,
                        "table_b_date": None,
                        "bulletin_url": str(resp.url),
                    }
                    entry[date_key] = r["date"]
                    entries.append(entry)

    return entries


async def scrape_and_store(db: aiosqlite.Connection, year: int, month: int, client: httpx.AsyncClient) -> int:
    """Scrape a bulletin and store results. Returns number of new entries added."""
    entries = await scrape_bulletin(year, month, client)
    added = 0

    for entry in entries:
        try:
            await db.execute(
                """
                INSERT OR IGNORE INTO visa_bulletins
                    (year, month, visa_category, country, table_a_date, table_b_date, bulletin_url)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    entry["year"],
                    entry["month"],
                    entry["visa_category"],
                    entry["country"],
                    entry["table_a_date"],
                    entry["table_b_date"],
                    entry["bulletin_url"],
                ),
            )
            added += 1
        except Exception as e:
            logger.error("Error storing bulletin entry: %s", e)

    await db.commit()
    return added


async def run_full_migration(db: aiosqlite.Connection):
    """Scrape all historical bulletins from October 2005 to present."""
    start_time = time.time()
    total_added = 0

    async with httpx.AsyncClient(
        headers={
            "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"
        },
    ) as client:
        now = datetime.now()
        # Visa bulletins use fiscal years; October 2005 bulletin is in FY2006
        for year in range(2005, now.year + 1):
            for month in range(1, 13):
                if year == now.year and month > now.month:
                    break

                cursor = await db.execute(
                    "SELECT id FROM visa_bulletins WHERE year = ? AND month = ?",
                    (year, month),
                )
                existing = await cursor.fetchone()
                if existing:
                    logger.info("Skipping %d-%02d (already exists)", year, month)
                    continue

                logger.info("Scraping bulletin for %d-%02d...", year, month)
                added = await scrape_and_store(db, year, month, client)
                total_added += added

                if added:
                    logger.info("  Added %d entries for %d-%02d", added, year, month)

    duration_ms = int((time.time() - start_time) * 1000)
    await db.execute(
        "INSERT INTO scraper_logs (status, bulletins_added, duration_ms) VALUES (?, ?, ?)",
        ("success", total_added, duration_ms),
    )
    await db.commit()

    logger.info("Migration complete: %d entries added in %dms", total_added, duration_ms)
    return total_added


async def run_latest_scrape(db: aiosqlite.Connection) -> int:
    """Check for the latest bulletin only (used by scheduler)."""
    start_time = time.time()
    now = datetime.now()

    months_to_check = []
    months_to_check.append((now.year, now.month))
    if now.month == 1:
        months_to_check.append((now.year - 1, 12))
    else:
        months_to_check.append((now.year, now.month - 1))

    total_added = 0
    async with httpx.AsyncClient(
        headers={
            "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36"
        },
    ) as client:
        for year, month in months_to_check:
            cursor = await db.execute(
                "SELECT id FROM visa_bulletins WHERE year = ? AND month = ?",
                (year, month),
            )
            existing = await cursor.fetchone()
            if existing:
                continue

            added = await scrape_and_store(db, year, month, client)
            total_added += added

            if added:
                await db.execute(
                    "INSERT INTO news (title, body, bulletin_year, bulletin_month) VALUES (?, ?, ?, ?)",
                    (
                        f"New Visa Bulletin: {month_name[month]} {year}",
                        f"The Visa Bulletin for {month_name[month]} {year} has been published. Check the latest dates!",
                        year,
                        month,
                    ),
                )
                await db.commit()

    duration_ms = int((time.time() - start_time) * 1000)
    status = "success" if total_added > 0 else "no_new_data"
    await db.execute(
        "INSERT INTO scraper_logs (status, bulletins_added, duration_ms) VALUES (?, ?, ?)",
        (status, total_added, duration_ms),
    )
    await db.commit()

    return total_added
