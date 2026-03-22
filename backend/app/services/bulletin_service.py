from datetime import date, timedelta

import aiosqlite


class BulletinService:
    def __init__(self, db: aiosqlite.Connection):
        self.db = db

    async def get_latest(self, category: str = "EB3") -> dict:
        cursor = await self.db.execute(
            """
            SELECT * FROM visa_bulletins
            WHERE visa_category = ?
            ORDER BY year DESC, month DESC
            LIMIT 10
            """,
            (category,),
        )
        rows = await cursor.fetchall()
        if not rows:
            return {"bulletin_date": None, "data": []}

        latest_year = rows[0]["year"]
        latest_month = rows[0]["month"]
        latest_rows = [r for r in rows if r["year"] == latest_year and r["month"] == latest_month]

        return {
            "bulletin_date": f"{latest_year}-{latest_month:02d}",
            "data": [dict(r) for r in latest_rows],
        }

    async def get_history(self, country: str = "VIETNAM", category: str = "EB3") -> dict:
        cursor = await self.db.execute(
            """
            SELECT * FROM visa_bulletins
            WHERE country = ? AND visa_category = ?
            ORDER BY year ASC, month ASC
            """,
            (country.upper(), category.upper()),
        )
        rows = await cursor.fetchall()
        data = [dict(r) for r in rows]
        return {
            "country": country.upper(),
            "category": category.upper(),
            "total_records": len(data),
            "data": data,
        }

    async def get_prediction(self, priority_date: date, country: str = "VIETNAM", category: str = "EB3") -> dict:
        disclaimer = (
            "This is a statistical estimate based on historical trends. "
            "Actual movement may vary significantly due to policy changes, "
            "demand fluctuations, and other factors."
        )

        cursor = await self.db.execute(
            """
            SELECT table_a_date, year, month FROM visa_bulletins
            WHERE country = ? AND visa_category = ? AND table_a_date IS NOT NULL AND table_a_date != 'C'
            ORDER BY year DESC, month DESC
            LIMIT 13
            """,
            (country.upper(), category.upper()),
        )
        rows = await cursor.fetchall()

        if len(rows) < 2:
            return {
                "priority_date": priority_date.isoformat(),
                "country": country.upper(),
                "current_table_a_date": None,
                "backlog_distance_days": None,
                "avg_monthly_movement_days": None,
                "estimated_months": None,
                "estimated_current_date": None,
                "disclaimer": disclaimer,
                "methodology": "Insufficient data for prediction",
            }

        current_table_a = self._parse_date(rows[0]["table_a_date"])
        if current_table_a is None:
            return {
                "priority_date": priority_date.isoformat(),
                "country": country.upper(),
                "current_table_a_date": rows[0]["table_a_date"],
                "backlog_distance_days": None,
                "avg_monthly_movement_days": None,
                "estimated_months": None,
                "estimated_current_date": None,
                "disclaimer": disclaimer,
                "methodology": "Cannot parse current Table A date",
            }

        movements = []
        for i in range(len(rows) - 1):
            newer = self._parse_date(rows[i]["table_a_date"])
            older = self._parse_date(rows[i + 1]["table_a_date"])
            if newer and older:
                diff = (newer - older).days
                movements.append(diff)

        if not movements:
            return {
                "priority_date": priority_date.isoformat(),
                "country": country.upper(),
                "current_table_a_date": current_table_a.isoformat(),
                "backlog_distance_days": None,
                "avg_monthly_movement_days": None,
                "estimated_months": None,
                "estimated_current_date": None,
                "disclaimer": disclaimer,
                "methodology": "Insufficient movement data",
            }

        avg_movement = sum(movements) / len(movements)
        backlog_days = (priority_date - current_table_a).days

        if backlog_days <= 0:
            return {
                "priority_date": priority_date.isoformat(),
                "country": country.upper(),
                "current_table_a_date": current_table_a.isoformat(),
                "backlog_distance_days": backlog_days,
                "avg_monthly_movement_days": round(avg_movement, 1),
                "estimated_months": 0,
                "estimated_current_date": "CURRENT",
                "disclaimer": "Your priority date is current! You may be eligible to file.",
                "methodology": f"{len(movements)}-month trailing average velocity",
            }

        estimated_months = backlog_days / avg_movement if avg_movement > 0 else None
        estimated_date = (
            (date.today() + timedelta(days=estimated_months * 30.44)).isoformat() if estimated_months else None
        )

        return {
            "priority_date": priority_date.isoformat(),
            "country": country.upper(),
            "current_table_a_date": current_table_a.isoformat(),
            "backlog_distance_days": backlog_days,
            "avg_monthly_movement_days": round(avg_movement, 1),
            "estimated_months": round(estimated_months, 1) if estimated_months else None,
            "estimated_current_date": estimated_date,
            "disclaimer": disclaimer,
            "methodology": f"{len(movements)}-month trailing average velocity",
        }

    async def get_countries(self) -> list[str]:
        cursor = await self.db.execute("SELECT DISTINCT country FROM visa_bulletins ORDER BY country")
        rows = await cursor.fetchall()
        return [r["country"] for r in rows]

    async def get_categories(self) -> list[str]:
        cursor = await self.db.execute("SELECT DISTINCT visa_category FROM visa_bulletins ORDER BY visa_category")
        rows = await cursor.fetchall()
        return [r["visa_category"] for r in rows]

    async def get_news(self, limit: int = 20) -> list[dict]:
        cursor = await self.db.execute(
            "SELECT * FROM news ORDER BY published_at DESC LIMIT ?",
            (limit,),
        )
        rows = await cursor.fetchall()
        return [dict(r) for r in rows]

    async def get_total_bulletins(self) -> int:
        cursor = await self.db.execute("SELECT COUNT(*) as cnt FROM visa_bulletins")
        row = await cursor.fetchone()
        return row["cnt"] if row else 0

    @staticmethod
    def _parse_date(date_str: str | None) -> date | None:
        if not date_str or date_str.upper() in ("C", "U", "CURRENT", "UNAVAILABLE"):
            return None
        try:
            return date.fromisoformat(date_str)
        except (ValueError, TypeError):
            return None
