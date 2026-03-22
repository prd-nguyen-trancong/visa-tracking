# EB-3 Visa Tracker App

A high-performance application to track US Visa Bulletin movements for EB-3 applicants, featuring historical data from 2005, interactive charts, and AI-driven wait time predictions.

---

## Architecture

```
visa-tracking-app/
├── backend/                  # FastAPI Python backend
│   ├── app/
│   │   ├── api/routes.py     # API endpoints
│   │   ├── core/             # Config & database
│   │   ├── models/           # DB models
│   │   ├── schemas/          # Pydantic schemas
│   │   ├── services/         # Business logic & prediction engine
│   │   └── scraper/          # travel.state.gov scraper
│   ├── scripts/
│   │   ├── seed_data.py      # Seed historical data
│   │   └── migrate.py        # Full scraper migration
│   ├── Dockerfile
│   └── pyproject.toml
├── mobile_app/               # Flutter mobile app
│   ├── lib/
│   │   ├── config/           # API config & theme
│   │   ├── models/           # Data models
│   │   ├── services/         # API service layer
│   │   ├── screens/          # Dashboard, History, Prediction, News
│   │   └── widgets/          # Reusable UI components
│   ├── integration_test/     # E2E tests
│   ├── test/                 # Unit tests
│   └── assets/.env           # API base URL config
├── docker-compose.yml
└── PROJECT_SPECIFICATION.md
```

---

## Quick Start

### Prerequisites

- Docker (or Podman) installed
- Flutter SDK 3.x installed
- Android device connected via USB (with USB debugging enabled)
- ADB installed

### 1. Start the Backend API

```bash
# From the project root
docker compose up -d

# Verify it's running
curl http://localhost:18100/health
```

The API starts on **port 18100** with seeded historical data (136 entries from 2005–2026).

### 2. Build & Install the Mobile App

```bash
cd mobile_app

# Install dependencies
flutter pub get

# Build debug APK
flutter build apk --debug

# Install on connected device
adb install -r -d build/app/outputs/flutter-apk/app-debug.apk

# Or run directly on device
flutter run -d <device_id>
```

### 3. Run Tests

```bash
# Unit tests
flutter test

# E2E integration tests on device
flutter test integration_test/app_test.dart -d <device_id>
```

---

## Configuring API URL for a New VPS

When you deploy the backend to a production VPS, you need to update the mobile app to point to the new API server.

### Step 1: Deploy Backend to VPS

```bash
# On your VPS, clone the repo and run:
docker compose up -d

# Verify
curl http://your-vps-ip:18100/health
```

### Step 2: Update the Mobile App API URL

Edit `mobile_app/assets/.env`:

```env
# Development (local network)
# API_BASE_URL=http://192.168.1.5:18100

# Production VPS
API_BASE_URL=https://api.your-domain.com
```

**Important notes:**

- For **HTTPS** (recommended for production): set up a reverse proxy (Nginx/Caddy) with SSL in front of the API
- For **HTTP** (development only): the Android manifest already has `android:usesCleartextTraffic="true"` enabled
- The **Android emulator** uses `10.0.2.2` to reach the host machine's `localhost`
- A **physical device** on the same WiFi uses your machine's local IP (e.g., `192.168.1.5`)

### Step 3: Rebuild the APK

After changing the `.env` file:

```bash
cd mobile_app
flutter build apk --debug
adb install -r -d build/app/outputs/flutter-apk/app-debug.apk
```

For a release build:

```bash
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### Environment Variable Reference

| Variable | Default | Description |
|---|---|---|
| `API_BASE_URL` | `http://10.0.2.2:18100` | Backend API base URL (no trailing slash) |

### Docker Environment Variables (Backend)

| Variable | Default | Description |
|---|---|---|
| `VISA_TRACKER_DEBUG` | `false` | Enable debug mode |
| `VISA_TRACKER_DATABASE_PATH` | `data/visa_tracker.db` | SQLite database file path |
| `VISA_TRACKER_SCRAPER_ENABLED` | `true` | Enable automatic scraping |
| `VISA_TRACKER_SCRAPER_INTERVAL_HOURS` | `6` | Hours between scrape checks |
| `VISA_TRACKER_CORS_ORIGINS` | `["*"]` | Allowed CORS origins (JSON array) |

---

## Building a Release APK

### Option A: Debug Build (Quick, for testing)

```bash
cd mobile_app
flutter build apk --debug
# Output: build/app/outputs/flutter-apk/app-debug.apk
```

### Option B: Release Build (Optimized, for distribution)

```bash
cd mobile_app
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

### Option C: App Bundle (For Play Store)

```bash
cd mobile_app
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

### Signing a Release Build

For Play Store distribution, you need a signing key:

```bash
# 1. Generate a keystore (one-time)
keytool -genkey -v -keystore ~/visa-tracker-key.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias visa-tracker

# 2. Create mobile_app/android/key.properties
cat > mobile_app/android/key.properties << 'EOF'
storePassword=<your-store-password>
keyPassword=<your-key-password>
keyAlias=visa-tracker
storeFile=/path/to/visa-tracker-key.jks
EOF

# 3. Update android/app/build.gradle.kts to use the keystore
# (See Flutter docs: https://docs.flutter.dev/deployment/android)
```

---

## Installing APK on Device

### Via USB (ADB)

```bash
# List connected devices
adb devices

# Install (allow downgrade if needed)
adb install -r -d build/app/outputs/flutter-apk/app-debug.apk

# Launch the app
adb shell am start -n com.visatracker.visa_tracker_app/.MainActivity
```

### Via File Transfer

1. Copy the APK file to your device (USB, cloud, email, etc.)
2. On the device, open the APK file
3. Allow "Install from unknown sources" if prompted
4. Tap Install

---

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | `/health` | Health check |
| GET | `/api/v1/latest` | Current month's bulletin data |
| GET | `/api/v1/history?country=VIETNAM&category=EB3` | Historical data |
| GET | `/api/v1/prediction?priority_date=2022-06-15&country=VIETNAM` | Wait time prediction |
| GET | `/api/v1/countries` | Available countries |
| GET | `/api/v1/categories` | Available visa categories |
| GET | `/api/v1/news` | News feed items |
| POST | `/api/v1/scraper/trigger` | Manually trigger scraper |
| GET | `/docs` | Swagger UI documentation |

---

## Production Deployment Checklist

1. **VPS Setup**
   - [ ] Install Docker on VPS
   - [ ] Clone repository to VPS
   - [ ] Run `docker compose up -d`
   - [ ] Verify `curl http://localhost:18100/health` returns healthy

2. **Reverse Proxy (Nginx)**
   - [ ] Install Nginx
   - [ ] Configure proxy pass to `localhost:18100`
   - [ ] Set up SSL with Let's Encrypt (certbot)
   - [ ] Test `https://api.your-domain.com/health`

3. **Mobile App**
   - [ ] Update `mobile_app/assets/.env` with production URL
   - [ ] Build release APK: `flutter build apk --release`
   - [ ] Test on device with production API
   - [ ] Run E2E tests: `flutter test integration_test/app_test.dart -d <device>`

4. **Monitoring**
   - [ ] Set up Docker restart policy (already `unless-stopped`)
   - [ ] Monitor scraper logs via API or database
   - [ ] Set up uptime monitoring for the health endpoint

---

## Troubleshooting

### App shows "Connection Error"
- Ensure the API is running: `docker compose ps`
- Check the API URL in `mobile_app/assets/.env`
- For physical devices: ensure device and server are on the same network
- Check `adb logcat | grep flutter` for detailed errors

### Gradle build fails
- Run `flutter clean && flutter pub get` and retry
- Ensure Android SDK licenses are accepted: `flutter doctor --android-licenses`
- Check Java version: requires JDK 17+

### Scraper not finding new data
- Bulletins are typically released between the 8th–15th of each month
- Check scraper logs: `curl http://localhost:18100/api/v1/news`
- Manually trigger: `curl -X POST http://localhost:18100/api/v1/scraper/trigger`
