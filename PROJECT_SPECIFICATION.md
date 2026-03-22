# EB-3 Visa Tracker App — Project Specification (2026 Edition)

> A high-performance application to track US Visa Bulletin movements, optimized for EB-3 (Employment-Based Third Preference) applicants.

---

## 1. Project Overview

### 1.1 Objective

Build a modern, data-driven application that empowers EB-3 visa applicants with:

- **Historical Data** — Complete Visa Bulletin records from January 2005 to present (~250+ entries)
- **Visual Trends** — Interactive charts showing Priority Date (PD) progression over time
- **AI-Driven Predictions** — Estimated wait times based on historical movement velocity

### 1.2 Target Users

- EB-3 visa applicants (primarily Vietnam & Worldwide chargeability areas)
- Immigration attorneys and consultants
- HR departments managing employee visa processes

---

## 2. Technical Stack

| Layer              | Technology                              | Rationale                                      |
| ------------------ | --------------------------------------- | ---------------------------------------------- |
| **Backend API**    | Python 3.12 + FastAPI                   | High-speed async API, auto-generated OpenAPI   |
| **Database**       | SQLite                                  | Lightweight, portable, zero-config             |
| **Crawler**        | Python (httpx + BeautifulSoup4)         | Async HTTP client with robust HTML parsing     |
| **Scheduler**      | APScheduler                             | In-process cron-like job scheduling            |
| **Containerization** | Docker + Docker Compose               | Reproducible builds, easy deployment           |
| **Mobile App**     | Flutter (Dart) — *Phase 3+*            | Cross-platform (Android first, then iOS)       |
| **Design Language** | 2026 Dark Mode (Bento Grid, Glassmorphism) | Modern aesthetic with high readability     |

---

## 3. Backend Architecture

### 3.1 API Endpoints

| Method | Endpoint                          | Description                                       |
| ------ | --------------------------------- | ------------------------------------------------- |
| GET    | `/api/v1/latest`                  | Current month's Visa Bulletin data                |
| GET    | `/api/v1/history`                 | Historical data (query: `country`, `category`)    |
| GET    | `/api/v1/prediction`              | Estimated wait time (query: `priority_date`, `country`) |
| GET    | `/api/v1/countries`               | List of supported chargeability areas             |
| GET    | `/api/v1/categories`              | List of supported visa categories                 |
| GET    | `/api/v1/news`                    | Latest bulletin release notifications             |
| POST   | `/api/v1/scraper/trigger`         | Manually trigger a scrape cycle (admin)           |
| GET    | `/health`                         | Health check endpoint                             |

### 3.2 Database Schema

```sql
-- Visa Bulletin entries (normalized)
CREATE TABLE visa_bulletins (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    year            INTEGER NOT NULL,
    month           INTEGER NOT NULL,
    visa_category   TEXT NOT NULL,          -- e.g., 'EB3'
    country         TEXT NOT NULL,          -- e.g., 'VIETNAM', 'WORLDWIDE'
    table_a_date    TEXT,                   -- Final Action Date (YYYY-MM-DD or 'C' for current)
    table_b_date    TEXT,                   -- Dates for Filing (YYYY-MM-DD or 'C' for current)
    bulletin_url    TEXT,                   -- Source URL for verification
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(year, month, visa_category, country)
);

-- Scraper run log
CREATE TABLE scraper_logs (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    run_at          TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status          TEXT NOT NULL,          -- 'success', 'failure', 'no_new_data'
    bulletins_added INTEGER DEFAULT 0,
    error_message   TEXT,
    duration_ms     INTEGER
);

-- News / internal mailbox items
CREATE TABLE news (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    title           TEXT NOT NULL,
    body            TEXT NOT NULL,
    bulletin_year   INTEGER,
    bulletin_month  INTEGER,
    published_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

### 3.3 Data Migration (2005 – Present)

- One-time migration script to scrape all historical Visa Bulletin data from `travel.state.gov`
- Handles multiple HTML table format changes across 20+ years
- Normalizes all dates to ISO 8601 (`YYYY-MM-DD`) or special values (`C` for current)
- Stores ~250+ entries covering EB-3 Vietnam and Worldwide

### 3.4 Live Crawler

- **Schedule**: Every 6 hours (bulletins typically released between the 8th–15th of each month)
- **Deduplication**: Skips already-ingested months
- **Logging**: Every run is recorded in `scraper_logs`
- **Resilience**: Retries with exponential backoff on transient failures

---

## 4. Prediction Engine

### 4.1 Algorithm

1. User inputs their **Priority Date (PD)**
2. System calculates **Backlog Distance**:

$$\text{Backlog Distance} = \text{User PD} - \text{Current Table A Date}$$

3. System computes **Average Monthly Movement Velocity** over the trailing 12 months
4. Estimated wait time:

$$\text{Estimated Months} = \frac{\text{Backlog Distance (days)}}{\text{Avg Monthly Movement (days/month)}}$$

5. Returns an **Estimated Current Date** with confidence disclaimer

### 4.2 Enhancements (Future)

- Weighted moving average (recent months weighted more heavily)
- Seasonal adjustment factors (October retrogression patterns)
- Monte Carlo simulation for confidence intervals

---

## 5. Development Roadmap

| Phase   | Task                                    | Deliverable                              | Status    |
| ------- | --------------------------------------- | ---------------------------------------- | --------- |
| Phase 1 | Scraper & Data Migration (2005–2026)    | SQLite DB with ~250+ entries             | **Active** |
| Phase 2 | FastAPI Development & Docker Setup      | Functional JSON API on port 18100        | **Active** |
| Phase 3 | Flutter UI/UX (Bento Grid + Dark Mode)  | Android APK (Alpha)                      | Planned   |
| Phase 4 | Prediction Logic & Chart Integration    | Android APK (Beta)                       | Planned   |
| Phase 5 | Optimization & iOS Porting              | Production Release (Play Store & App Store) | Planned |

---

## 6. Acceptance Criteria

| Criterion          | Requirement                                                                 |
| ------------------ | --------------------------------------------------------------------------- |
| **Data Integrity** | EB-3 dates must match official Department of State records exactly          |
| **Performance**    | API response time < 300ms; charts render without stuttering                 |
| **UI**             | 2026 "Dark Bento" aesthetic (rounded corners, high contrast, clean type)    |
| **Offline Mode**   | App caches SQLite/JSON data for offline chart viewing                       |
| **Reliability**    | Crawler handles format changes gracefully with alerting on failures         |

---

## 7. API Response Formats

### `GET /api/v1/latest`

```json
{
  "bulletin_date": "2026-03",
  "data": [
    {
      "visa_category": "EB3",
      "country": "VIETNAM",
      "table_a_date": "2020-06-01",
      "table_b_date": "2021-03-01"
    },
    {
      "visa_category": "EB3",
      "country": "WORLDWIDE",
      "table_a_date": "2023-01-01",
      "table_b_date": "2024-06-01"
    }
  ]
}
```

### `GET /api/v1/prediction?priority_date=2022-06-15&country=VIETNAM`

```json
{
  "priority_date": "2022-06-15",
  "country": "VIETNAM",
  "current_table_a_date": "2020-06-01",
  "backlog_distance_days": 745,
  "avg_monthly_movement_days": 28.5,
  "estimated_months": 26.1,
  "estimated_current_date": "2028-05-15",
  "disclaimer": "This is a statistical estimate based on historical trends. Actual movement may vary significantly due to policy changes, demand fluctuations, and other factors.",
  "methodology": "12-month trailing average velocity"
}
```

---

*Document Version: 1.0 — March 2026*
