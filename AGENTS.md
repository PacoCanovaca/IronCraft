# AGENTS.md

## 1. Project & Monorepo Layout
IronCraft is a cross-platform workout management app (**Web, Android, iOS**). Phase 1: manual workout creation (straight sets, supersets, circuits; timed rest, EMOM, AMRAP, min-time, Tabata) & execution. Phase 2: AI workout generation in backend.

- `/frontend` — Flutter 3.x (pinned via FVM), Dart
- `/backend` — Python 3.12+, FastAPI `0.115+`, `uv`, SQLAlchemy `2.0+` (async + `asyncpg`), Pydantic v2, Alembic
- `/e2e` — Playwright (E2E & Visual QA against Flutter Web)
- `/docs` — Architecture & design docs (`plan_de_arquitectura.md`, `designPlan.md`)
- `docker-compose.yml` — PostgreSQL 16/17 (local infra). Flutter and FastAPI run natively on host.

---

## 2. Architecture & Implementation Rules

### Backend (`/backend`)
- **Strict Layered Architecture:** `api/v1/` (routers, HTTP only, zero business logic) → `schemas/` (Pydantic v2 DTOs) → `services/` (business logic) → `repositories/` (SQLAlchemy queries) → `models/` (ORM).
- **Validation:** Combine Pydantic v2 schemas (structure/types) with FastAPI `Depends()` (contextual/DB checks before hitting services).
- **API Contract (`/api/v1/...`):**
  - Success: `{ "data": ..., "meta": {} }`
  - Error: `{ "error": { "code": "ERROR_CODE", "message": "...", "details": [] } }`
- **Auth & Permissions:**
  - JWT Bearer Tokens: short-lived Access Token (15–30m) + long-lived Refresh Token (7–30d, stored hashed in DB).
  - Roles: `user` (read-only global exercises; full CRUD on own routines/sessions) and `admin` (full access).
  - **Ownership:** Always verify `resource.user_id == current_user.id` in services; return `403` (or `404`) on mismatch.

### Database (PostgreSQL + SQLAlchemy)
- **Foundational Rule:** Every ORM model MUST inherit from `BaseModelMixin`, providing:
  - `id`: `UUID` primary key (prefer **UUIDv7**)
  - `created_at`, `updated_at`: `DateTime(timezone=True)` in **UTC**
  - `deleted_at`: `DateTime(timezone=True)` in **UTC** (mandatory soft deletes)
- **Migrations & Seeders:** All schema changes via Alembic (`--autogenerate`). Seeders (`scripts/seed_exercises.py`) must be idempotent.
- **Core Domain Hierarchy:** `routines` → `workout_blocks` (grouping type, time protocol, `JSONB` for protocol params) → `block_exercises` (exercise ref, order, sets, reps, weight).

### Frontend (`/frontend`)
- **Visual Design Reference:** ALWAYS review `docs/designPlan.md` before making any visual design decision (creating or editing screens, layouts, or visual components).
- **Design System:** Centralized Dart Design Tokens (`AppColors`, `AppSpacing`, `AppRadius`, `AppTypography`) via `ThemeData` and `ThemeExtension`. Do NOT use CSS/Tailwind.
- **State Management (Riverpod v2/v3):**
  - Server state: `AsyncNotifierProvider` / `FutureProvider` (invalidate with `ref.invalidate(...)` after mutations).
  - Global UI state: synchronous `NotifierProvider` (auth session, theme, filters, active workout timer).
- **Routing & HTTP:** `go_router` (auth redirects, web URLs, deep links). Single centralized `Dio` client with `AuthInterceptor` (Bearer injection + 401 refresh) and `ErrorInterceptor` (maps API error JSON to typed Dart exceptions).
- **Language:** Code, commits, API, and UI strings in **English**. Centralize all UI strings (`.arb` or string map); no hardcoded literals in widgets.

### Naming Conventions
| Element | Flutter / Dart | Python (FastAPI) | PostgreSQL |
|---|---|---|---|
| Files & dirs | `snake_case.dart` | `snake_case.py` | — |
| Classes / Schemas / Widgets | `PascalCase` | `PascalCase` | — |
| Variables / Functions | `camelCase` | `snake_case` | — |
| Constants | `lowerCamelCase` | `UPPER_SNAKE_CASE` | — |
| Tables & columns | — | — | `snake_case` (plural tables) |
| REST endpoints | — | `kebab-case` (plural) | — |

---

## 3. Agent Autonomy & Guardrails

- **Autonomous (execute without asking):** Screens, widgets, CRUD endpoints, services, repositories, tests, seeders, local refactors, linting, and Visual QA fixes.
- **Ask before executing:** Adding external dependencies (`pubspec.yaml` / `pyproject.toml`), changing auth/permissions, altering the standard API response envelope, or changing structural DB table relations.
- **Strictly Prohibited:**
  - Editing already-applied Alembic migrations (always create a new one).
  - Putting business logic in FastAPI routers or Flutter widgets.
  - Committing secrets or bypassing/weakening tests to force a pass.

---

## 4. Testing & Visual QA

1. **Backend (`pytest` + `httpx`):** Unit tests for business logic + integration tests against a test PostgreSQL DB verifying `200`, `401`, `403`, and `422`.
2. **Frontend (`flutter test`):** Unit tests for Riverpod providers + widget tests for key components.
3. **E2E & Visual QA (Playwright on Flutter Web):**
   - **Mandatory:** Enable `SemanticsBinding.instance.ensureSemantics()` on web startup.
   - Every interactive element must have a clear `Semantics(identifier: '...', label: '...')` or `Key`.
   - Visual QA viewports: mobile (`390x844`) and desktop (`1440x900`).

---

## 5. Key Commands

- **Starting Local Servers:** Whenever asked to start/spin up the local servers, ALWAYS ensure Docker Desktop is running (launch `C:\Program Files\Docker\Docker\Docker Desktop.exe` detached via `Invoke-CimMethod -ClassName Win32_Process -MethodName Create` so it survives command exit, and wait for `docker info` if stopped), then run `docker compose up -d` (PostgreSQL DB container) automatically alongside FastAPI (`8000`) and Flutter Web (`8080`).

```bash
# Infra
docker compose up -d
docker compose down

# Backend (/backend)
uv run uvicorn app.main:app --reload --port 8000
uv run alembic upgrade head
uv run alembic revision --autogenerate -m "msg"
uv run python -m scripts.seed_exercises
uv run ruff check . --fix && uv run ruff format .
uv run pytest

# Frontend (/frontend)
flutter run -d chrome --web-port=8080
flutter analyze
dart format .
flutter test

# E2E / Visual QA (/e2e)
npx playwright test
```

---

## 6. Security & Environment
- Keep `.env.example` synced; `.env` is always gitignored.
- **Backend:** Validate all env vars on startup with `pydantic-settings`.
- **Frontend:** Never store secrets. Pass public config (`API_BASE_URL`) via `--dart-define-from-file=.env.json`.
- **CORS:** Dev fixed to `http://localhost:8080` and `http://127.0.0.1:8080` (no `*` with `allow_credentials=True`). Prod injected via `CORS_ORIGINS`.