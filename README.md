# CampusConnect (Full-Stack Monorepo)

Combined **Flutter** frontend and **Laravel 13 + Sanctum** REST API backend backed by **Supabase PostgreSQL**, ready for deployment on **Railway**.

## Repository Structure

```text
campusconnect/
├── backend/                # Laravel 13 API (/api/v1/*) + Railway Dockerfile
│   ├── config/database.php # Default pgsql connection tuned for Supabase Pooler + SSL
│   ├── config/cors.php     # CORS for Flutter Web & mobile clients
│   ├── Dockerfile          # PHP 8.4 + Apache + pdo_pgsql + Railway entrypoint
│   └── railway.json        # Railway build & /api/v1/health check config
├── frontend/               # Flutter app (Mobile, Desktop, Web) + Railway Dockerfile
│   ├── lib/                # Auth, Announcements, Events/RSVP, Schedule, Notifications, Students CRUD
│   ├── Dockerfile          # Flutter Web release build + Nginx SPA server
│   └── railway.json        # Railway build & /health check config
├── supabase/               # Supabase PostgreSQL SQL scripts
│   ├── schema.sql          # Full schema (all 14 migrations + RLS enabled + migrations table)
│   └── seed.sql            # Sample users, announcements, events, schedules, notifications, students
└── scripts/
    └── start-backend.ps1   # Local Windows helper to run Laravel with pdo_pgsql enabled
```

---

## 1. Set Up the Supabase Database

1. Open your project in the [Supabase Dashboard](https://supabase.com/dashboard).
2. Click **Connect** (top bar) -> **Connection String** -> choose **Transaction pooler** (port `6543`, IPv4 compatible — **required for Railway**) or **Session pooler** (port `5432`).
   - Example URI:
     ```text
     postgresql://postgres.<project-ref>:<your-db-password>@aws-0-<region>.pooler.supabase.com:6543/postgres?sslmode=require
     ```
3. Initialize the schema using **either** method (both are compatible and idempotent):
   - **Option A — Supabase SQL Editor:** Paste and run `supabase/schema.sql`, then optionally run `supabase/seed.sql` for demo data.
   - **Option B — Automatic on Railway:** Set `RUN_MIGRATIONS=true` (and `RUN_SEED=true` for first deploy only) on the Railway backend service.

---

## 2. Deploy to Railway

Push this folder to a GitHub repository (or deploy directly with Railway CLI / Railway plugin), then create **two services** inside one Railway project pointing to the same repo:

### Service A: Backend API (`backend`)
- **Root Directory:** `backend`
- Railway auto-detects `backend/railway.json` and `backend/Dockerfile`.
- **Environment Variables to set in Railway:**

| Variable | Example Value |
| --- | --- |
| `APP_NAME` | `CampusConnect` |
| `APP_ENV` | `production` |
| `APP_DEBUG` | `false` |
| `APP_KEY` | `base64:...` (generate via `php artisan key:generate --show`) |
| `APP_URL` | `https://<your-backend-domain>.up.railway.app` |
| `LOG_CHANNEL` | `stderr` |
| `DB_CONNECTION` | `pgsql` |
| `DATABASE_URL` | `postgresql://postgres.<ref>:<password>@aws-0-<region>.pooler.supabase.com:6543/postgres?sslmode=require` |
| `DB_SSLMODE` | `require` |
| `DB_EMULATE_PREPARES` | `true` |
| `CORS_ALLOWED_ORIGINS` | `*` (or `https://<your-frontend-domain>.up.railway.app`) |
| `RUN_MIGRATIONS` | `true` |
| `RUN_SEED` | `true` (set back to `false` after initial seed if desired) |

- Generate a public domain in Railway Networking and verify:
  - `GET https://<your-backend-domain>.up.railway.app/api/v1/health`
  - `GET https://<your-backend-domain>.up.railway.app/api/v1/health/db`

### Service B: Flutter Web Frontend (`frontend`)
- **Root Directory:** `frontend`
- Railway auto-detects `frontend/railway.json` and `frontend/Dockerfile`.
- **Environment Variables to set in Railway:**

| Variable | Example Value |
| --- | --- |
| `BASE_URL` | `https://<your-backend-domain>.up.railway.app/api/v1` |

- Railway passes `BASE_URL` automatically into `flutter build web --release --dart-define=BASE_URL=...`.
- Generate a public domain for the frontend service and open it in your browser.

### Building Flutter Mobile (Android / iOS) Against Railway
Point mobile builds directly at your deployed Railway API:
```bash
cd frontend
flutter run --dart-define=BASE_URL=https://<your-backend-domain>.up.railway.app/api/v1
# Or release APK:
flutter build apk --release --dart-define=BASE_URL=https://<your-backend-domain>.up.railway.app/api/v1
```

---

## 3. Local Development

### Backend
1. Edit `backend/.env` and fill in your Supabase Pooler `DATABASE_URL` (or `DB_HOST` / `DB_PORT` / `DB_USERNAME` / `DB_PASSWORD`).
2. Run migrations, seed, and start the server (on Windows if `pdo_pgsql` is not enabled globally in `php.ini`):
   ```powershell
   .\scripts\start-backend.ps1 -Migrate -Seed
   ```
   Or directly if `pdo_pgsql` is enabled in `php.ini`:
   ```bash
   cd backend
   php artisan migrate --seed
   php artisan serve --host=0.0.0.0 --port=8000
   ```

### Frontend
```bash
cd frontend
flutter pub get
flutter run -d chrome
# Android emulator automatically uses http://10.0.2.2:8000/api/v1
```

---

## Demo Accounts (from `supabase/seed.sql` / `DatabaseSeeder`)

| Role | Email | Password |
| --- | --- | --- |
| Student | `student@university.edu` | `password123` |
| Faculty | `msantos@university.edu` | `faculty@2025` |
| Admin | `admin@university.edu` | `admin@2025` |
