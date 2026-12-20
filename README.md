# 📖 IronCraft

**IronCraft** is a cross-platform workout management application for **Web, Android, and iOS** designed for both individual athletes and personal trainers.

It solves the fragmentation of managing structured strength and conditioning workouts by combining a flexible routine builder (supporting straight sets, supersets, and circuits paired with fixed rest, EMOM, AMRAP, For Time, and Tabata protocols) with live session execution, set-by-set performance logging, progress dashboards, and trainer-led client and group TV session workflows.

> For deep architectural decisions and visual specifications, see [`docs/architecturePlan.md`](docs/architecturePlan.md) and [`docs/designPlan.md`](docs/designPlan.md).

---

## 🛠️ Tech Stack

| Layer | Technologies |
| --- | --- |
| **Frontend** | Flutter 3.x (Dart, pinned via FVM), Riverpod 3, `go_router`, `dio`, `flutter_secure_storage`, Google Fonts |
| **Backend** | Python 3.12+, FastAPI, `uv`, SQLAlchemy 2.0 (async + `asyncpg`), Pydantic v2, Alembic, PyJWT, Argon2 (`pwdlib`) |
| **Database & Infra** | PostgreSQL 16 (`docker-compose`), Cloudinary (optional exercise media storage) |
| **Testing & Quality** | `pytest`, `httpx`, `ruff`, `flutter test`, `flutter analyze`, Playwright (E2E & Visual QA) |

---

## 🖼️ Visual Features & Interface

IronCraft features a responsive Material interface (desktop and mobile) with light/dark design tokens, bilingual localization (English / Spanish), live workout timers, and a dedicated **Group TV Mode** for trainers running timed group sessions.

| View | Preview |
| --- | --- |
| **Dashboard & Progress Overview** | ![Dashboard screenshot](https://placehold.co/800x450?text=IronCraft+Dashboard) |
| **Routine Builder (Blocks & Protocols)** | ![Routine builder screenshot](https://placehold.co/800x450?text=Routine+Builder) |
| **Active Workout & Live Timer** | ![Active workout GIF](https://placehold.co/800x450?text=Active+Session+Timer) |
| **Trainer Clients & Group TV Mode** | ![Group TV mode screenshot](https://placehold.co/800x450?text=Group+TV+Session) |

---

## 🚀 Installation & Getting Started

### Prerequisites

- **Docker** & **Docker Compose** (for PostgreSQL)
- **Python 3.12+** and [`uv`](https://docs.astral.sh/uv/)
- **Flutter SDK** (stable channel; FVM recommended via `frontend/.fvmrc`)

### 1. Clone the repository

```bash
git clone https://github.com/PacoCanovaca/IronCraft.git
cd IronCraft
```

### 2. Configure environment files

```bash
cp .env.example .env
cp backend/.env.example backend/.env
```

Review and update the values in `backend/.env` before starting the backend (see [Environment Configuration](#-environment-configuration)).

### 3. Start PostgreSQL

```bash
docker compose up -d
```

### 4. Install dependencies, migrate, and start the Backend (`:8000`)

```bash
cd backend
uv sync
uv run alembic upgrade head
uv run python -m scripts.seed_exercises
uv run uvicorn app.main:app --reload --port 8000
```

Once running, interactive API documentation is available at:
- **Swagger UI:** `http://localhost:8000/docs`
- **ReDoc:** `http://localhost:8000/redoc`

### 5. Install dependencies and start the Frontend (`:8080`)

In a new terminal from the repository root:

```bash
cd frontend
flutter pub get
flutter run -d chrome --web-port=8080
```

> To target a custom API host, pass `--dart-define=API_BASE_URL=http://localhost:8000` (or `--dart-define-from-file=.env.json`).

---

## ⚙️ Environment Configuration

> **Security Warning:** Never commit `.env`, `backend/.env`, or any file containing real credentials or production signing keys. Both `.env` files are gitignored; keep `.env.example` files as templates only.

### Root `.env` (Docker Compose / PostgreSQL)

| Variable | Description | Default |
| --- | --- | --- |
| `POSTGRES_USER` | PostgreSQL database username | `ironcraft` |
| `POSTGRES_PASSWORD` | PostgreSQL database password | `ironcraft` |
| `POSTGRES_DB` | PostgreSQL database name | `ironcraft` |
| `POSTGRES_PORT` | Host port mapped to PostgreSQL `5432` | `5433` |

### `backend/.env` (FastAPI)

Validated at startup via `pydantic-settings`:

| Variable | Required | Description |
| --- | --- | --- |
| `APP_NAME` | No | Service display name (`IronCraft API`) |
| `APP_ENV` | No | Runtime environment (`development`, `production`) |
| `DATABASE_URL` | Yes | Async SQLAlchemy connection string (`postgresql+asyncpg://...`) |
| `JWT_SECRET_KEY` | Yes | Signing secret for JWTs (**use >= 32 random bytes in production**) |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | No | Access token TTL in minutes (default: `30`) |
| `REFRESH_TOKEN_EXPIRE_DAYS` | No | Refresh token TTL in days (default: `14`) |
| `PASSWORD_RESET_EXPIRE_MINUTES` | No | Password reset token TTL in minutes (default: `30`) |
| `FRONTEND_BASE_URL` | No | Base URL used in password reset links (`http://localhost:8080`) |
| `CORS_ORIGINS` | Yes | JSON array of allowed origins (never use `"*"` with credentials) |
| `CLOUDINARY_CLOUD_NAME` | No | Cloudinary cloud name for exercise media uploads |
| `CLOUDINARY_API_KEY` | No | Cloudinary API key |
| `CLOUDINARY_API_SECRET` | No | Cloudinary API secret |
| `CLOUDINARY_FOLDER` | No | Target Cloudinary folder (`ironcraft/exercises`) |

### Frontend (`--dart-define`)

| Variable | Default | Description |
| --- | --- | --- |
| `API_BASE_URL` | `http://localhost:8000` | Base URL of the IronCraft FastAPI backend |

---

## 📂 Project Structure

```text
IronCraft/
├── backend/                     # FastAPI REST API (strict layered architecture)
│   ├── alembic/                 # Database migrations
│   ├── app/
│   │   ├── api/v1/              # HTTP routers & dependency injection (no business logic)
│   │   ├── core/                # Config, async DB session, security, exception handlers
│   │   ├── models/              # SQLAlchemy 2.0 ORM entities (BaseModelMixin + soft deletes)
│   │   ├── repositories/        # Data access & SQLAlchemy queries
│   │   ├── schemas/             # Pydantic v2 request/response DTOs
│   │   └── services/            # Domain & business logic, ownership/RBAC checks
│   ├── scripts/                 # Idempotent DB seeders & exercise media utilities
│   └── tests/                   # Pytest unit & integration test suite
├── frontend/                    # Flutter cross-platform app (Web, Android, iOS)
│   └── lib/
│       ├── core/                # Config, l10n, Dio HTTP client, GoRouter, theme tokens
│       └── features/            # Feature-first modules (auth, dashboard, exercises,
│                                # routines, sessions, trainer, profile)
├── e2e/                         # Playwright E2E & Visual QA setup
├── docs/                        # Architecture & visual design documentation
└── docker-compose.yml           # Local PostgreSQL 16 service
```

---

## 📡 API Reference

All endpoints are versioned under `/api/v1` and follow a standardized JSON envelope:
- **Success:** `{ "data": ..., "meta": {} }`
- **Error:** `{ "error": { "code": "ERROR_CODE", "message": "...", "details": [] } }`

| Endpoint | Methods | Access Level | Description |
| --- | --- | --- | --- |
| `/api/v1/health` | `GET` | Public | Service & database health check |
| `/api/v1/auth/register`, `/login`, `/refresh` | `POST` | Public | Account registration, login, and token rotation |
| `/api/v1/auth/forgot-password`, `/reset-password` | `POST` | Public | Password recovery flow |
| `/api/v1/auth/me`, `/logout` | `GET`, `POST` | Authenticated | Current user profile and session revocation |
| `/api/v1/users/me`, `/users/me/change-password` | `PATCH`, `POST` | Authenticated | Update profile details and rotate password |
| `/api/v1/exercises` | `GET` | Authenticated | Browse and filter the global exercise catalog |
| `/api/v1/routines`, `/routines/{id}` | `GET`, `POST`, `PATCH`, `DELETE` | Authenticated (Owner) | Full CRUD for workout routines, blocks, and exercises |
| `/api/v1/workout-sessions`, `/workout-sessions/{id}` | `GET`, `POST`, `PATCH`, `DELETE` | Authenticated (Owner) | Start, update, complete, and review workout sessions |
| `/api/v1/workout-sessions/{id}/logs[/{log_id}]` | `POST`, `PATCH`, `DELETE` | Authenticated (Owner) | Log, edit, or remove individual exercise sets |
| `/api/v1/dashboard/summary` | `GET` | Authenticated | Aggregated training metrics and recent activity |
| `/api/v1/clients`, `/clients/{id}` | `GET`, `POST`, `PATCH`, `DELETE` | `trainer`, `admin` | Manage trainer client profiles |
| `/api/v1/client-groups`, `/client-groups/{id}` | `GET`, `POST`, `PATCH`, `DELETE` | `trainer`, `admin` | Manage client groups and group memberships |

> For full request/response schemas and interactive testing, open Swagger UI at `http://localhost:8000/docs`.

---

## 🗄️ Data Model

All entities inherit from `BaseModelMixin`, providing UUID primary keys, UTC timestamps (`created_at`, `updated_at`), and soft-delete support (`deleted_at`).

- **Users & Auth (`users`, `refresh_tokens`, `password_reset_tokens`):** Accounts with role assignments, Argon2 password hashes, hashed refresh tokens, and expiring reset tokens.
- **Exercise Catalog (`exercises`):** Global library categorized by muscle group, equipment type, and exercise type, with optional media links.
- **Routine Hierarchy (`routines` → `workout_blocks` → `block_exercises`):** A user-owned routine contains ordered workout blocks (defining grouping type such as straight set, superset, or circuit, and timing protocol with JSONB configuration), each referencing ordered catalog exercises with target sets, reps, and load.
- **Execution & Tracking (`workout_sessions` → `session_logs`):** Represents a performed workout (individual or group mode) linked optionally to a source routine, containing granular per-set logs of actual reps, weight, and duration.
- **Trainer Management (`clients`, `client_groups`, `client_group_members`):** Trainer-owned clients and many-to-many group rosters used to organize coaching and group sessions.

---

## 🔐 Authentication & Roles

IronCraft uses **stateless JWT Bearer authentication** paired with database-backed refresh tokens:

1. **Login / Register:** Returns a short-lived **Access Token** (default 30 min) and a long-lived **Refresh Token** (default 14 days, stored hashed in PostgreSQL).
2. **Automatic Refresh:** The Flutter `Dio` client injects the Bearer token via `AuthInterceptor` and transparently refreshes expired access tokens on `401` responses.
3. **Revocation:** Logout revokes the refresh token; changing a password invalidates existing access tokens via an embedded password fingerprint check.

### Roles & Permissions (RBAC)

| Role | Permissions |
| --- | --- |
| **`user`** | Read-only access to the global exercise catalog; full CRUD on own routines, workout sessions, logs, dashboard, and profile. |
| **`trainer`** | All `user` permissions, plus full CRUD on own `clients` and `client-groups` and access to group session workflows. |
| **`admin`** | Elevated access across platform resources and trainer endpoints. |

Ownership (`resource.user_id == current_user.id`) is strictly enforced in the service layer for all user-scoped resources.

---

## 🧪 Scripts & Testing

### Database Seeders

Run from `/backend` (both seeders are idempotent):

```bash
# Populate the global exercise catalog
uv run python -m scripts.seed_exercises

# Populate sample routines for active users
uv run python -m scripts.seed_routines
```

### Backend Tests & Linting

Run from `/backend`:

```bash
uv run pytest
uv run ruff check . --fix && uv run ruff format .
```

### Frontend Tests & Static Analysis

Run from `/frontend`:

```bash
flutter test
flutter analyze
dart format .
```

### E2E & Visual QA

Run from `/e2e` (requires backend and Flutter Web running locally):

```bash
npx playwright test
```

---

## 👨‍💻 Author & License

- **Author:** [Your Name / Paco Canovaca](https://github.com/PacoCanovaca)
- **Repository:** [github.com/PacoCanovaca/IronCraft](https://github.com/PacoCanovaca/IronCraft)
- **Contact:** [your.email@example.com](mailto:your.email@example.com)

### License

This project is licensed under the **MIT License** — see the `LICENSE` file for details (or update this section with your chosen license).
