# Architecture Plan — Cross-Platform Workout Management Application

## Overview and Scope

*   **Product type:** Cross-platform application (**Web, Android, and iOS**) for workout management and execution with an exercise database and user system.
*   **Phase 1 (Manual — MVP):**
    *   Read-only global exercise catalog for standard users.
    *   Full CRUD management and execution of routines and sessions per user.
    *   Support for exercise grouping types: *straight sets*, *supersets*, and *circuits*.
    *   Support for timing and rest protocols: fixed rest, EMOM, AMRAP, For Time (minimum time), and Tabata.
    *   Per-exercise configuration of sets, repetitions, and weights.
*   **Phase 2 (Future — AI Automation):**
    *   Automatic workout generation from the backend (Python/FastAPI) based on user preferences, training parameters, and selected exercises.

---

## 1. Repository Structure and Environment

*   **Organization:** Single monorepo (`/frontend`, `/backend`, `/e2e`, `/docs`).
*   **Stack and versions:**

| Layer | Technology | Version / Tool | Notes |
|---|---|---|---|
| **Client** | Flutter / Dart | Latest stable **3.x** | Version pinned in the repository with **FVM**. |
| **Backend** | Python + FastAPI | **Python 3.12** (or 3.13) + FastAPI `0.115+` | Python 3.12 prioritized for AI/ML ecosystem compatibility. |
| **Python Manager** | `uv` | Latest stable | Unified virtual environment, dependency, and execution management. |
| **ORM / Migrations** | SQLAlchemy + Alembic | **SQLAlchemy 2.0+** (`async` + `asyncpg`) | Typed declarative style (`Mapped[...]`) and **Pydantic v2**. |
| **Database** | PostgreSQL | **PostgreSQL 16 or 17** | Option to migrate to `pgvector/pgvector:pg16` image in Phase 2. |

*   **Hybrid local environment:**
    *   **Docker Compose:** PostgreSQL (and future auxiliary services such as Redis or queues for AI tasks).
    *   **Native on local host:** Flutter (direct access to Chrome, emulators, and *hot reload*) and FastAPI via `uv run uvicorn`. A `Dockerfile` will be included in `/backend` for CI and deployment.

---

## 2. Backend Architecture and API Contract

*   **Internal pattern (Layered Architecture):**
    1.  `api/v1/` (Routers): HTTP handling, dependency injection, and delegation to the service layer. Zero business logic.
    2.  `schemas/` (Pydantic v2 DTOs): strict input validation, typing, and output serialization.
    3.  `services/`: business logic, domain validations, and future AI orchestration.
    4.  `repositories/`: data access against PostgreSQL via SQLAlchemy.
    5.  `models/`: ORM entities.
*   **Pre-service validation:** Combination of **Pydantic v2 schemas** (structural and type validation) and **FastAPI Dependencies (`Depends()`)** for contextual or database checks before hitting the service layer.
*   **REST API Contract:**
    *   Path versioning: `/api/v1/...`
    *   Standard success response:
        ```json
        { "data": {}, "meta": {} }
        ```
    *   Standard error response:
        ```json
        { "error": { "code": "ERROR_CODE", "message": "...", "details": [] } }
        ```
*   **Authentication and Authorization:**
    *   **JWT Bearer Tokens:** Short-lived Access Token (15–30 min) + long-lived Refresh Token (7–30 days), stored hashed in PostgreSQL and securely persisted on the client (`flutter_secure_storage`).
    *   **Permission model (lightweight RBAC + Ownership):**
        *   `user`: read-only access to the global exercise catalog (no custom exercise creation in this phase) and full CRUD on their own routines and sessions.
        *   `admin`: full control over the global exercise catalog and system administration.
        *   **Ownership:** every service that reads, updates, or deletes routines or sessions validates `resource.user_id == current_user.id`, returning `403 Forbidden` (or `404`) on mismatch.

---

## 3. Database and Persistence

*   **Mandatory foundational task before modeling entities:** Create the **`BaseModelMixin`** base class in SQLAlchemy that automatically injects into every table:
    *   `id`: `UUID` primary key (**UUIDv7** recommended for B-Tree index performance).
    *   `created_at`: `DateTime(timezone=True)` in **UTC**.
    *   `updated_at`: `DateTime(timezone=True)` in **UTC**.
    *   `deleted_at`: `DateTime(timezone=True)` in **UTC** for mandatory *soft deletes*.
*   **Migrations and Seeders:**
    *   Manual schema modifications are prohibited; all changes go through **Alembic** (`alembic revision --autogenerate`).
    *   Idempotent seeder (`scripts/seed_exercises.py`) fed from a structured JSON file to populate the initial global exercise catalog.
*   **Planned workout domain hierarchy:**
    *   `routines` -> `workout_blocks` (grouping type, timing protocol, and `JSONB` field for protocol-specific parameters such as EMOM, AMRAP, Tabata, or rest periods) -> `block_exercises` (exercise reference, order, sets, reps, and weight).

---

## 4. Frontend and Cross-Platform Strategy

*   **Single codebase:** Flutter for Web, Android, and iOS consuming the same REST API.
*   **Design system and styling:** Centralized **Design Tokens** in Dart (`AppColors`, `AppSpacing`, `AppRadius`, `AppTypography`) wired to `ThemeData` and `ThemeExtension` (Tailwind CSS ruled out as it does not apply to Flutter's rendering engine).
*   **State management with Riverpod (v2/v3):**
    *   **Server state:** Asynchronous providers (`AsyncNotifierProvider` / `FutureProvider`) connected to HTTP repositories to manage caching, `loading`/`data`/`error` states, and invalidations (`ref.invalidate(...)`) after mutations.
    *   **Global UI state:** Lightweight synchronous providers (`NotifierProvider`) for authenticated session, visual theme, active filters, and timer state during active workouts.
*   **Routing:** `go_router` with support for clean Web URLs, mobile *deep linking*, and authentication-based redirects.
*   **HTTP client layer:** Single centralized **`Dio`** instance with two interceptors:
    *   `AuthInterceptor`: injects `Authorization: Bearer <token>` and handles automatic token refresh on `401` responses.
    *   `ErrorInterceptor`: transforms FastAPI's standard error JSON into typed Dart exceptions.

---

## 5. Operational Rules, Testing, and Commands (Foundation for `AGENTS.md`)

*   **Language:** Code, commits, tables, endpoints, and initial UI text in **English**, centralizing visible strings in `.arb` files or a string map (no hardcoded literals in widgets).
*   **Naming conventions:**

| Element | Flutter / Dart | Python (FastAPI) | PostgreSQL |
|---|---|---|---|
| **Files and directories** | `snake_case.dart` | `snake_case.py` | — |
| **Classes / Schemas / Widgets** | `PascalCase` | `PascalCase` | — |
| **Variables / Functions / Methods** | `camelCase` | `snake_case` | — |
| **Constants** | `lowerCamelCase` | `UPPER_SNAKE_CASE` | — |
| **Tables and columns** | — | — | `snake_case` (plural tables) |
| **REST endpoints** | — | `kebab-case` (plural) | — |

*   **Agent autonomy levels:**
    *   **Full autonomy:** screens, widgets, CRUD endpoints, services, repositories, tests, seeders, local refactors, and linting or Visual QA fixes.
    *   **Ask before executing:** installing new dependencies (`pubspec.yaml` / `pyproject.toml`), changing authentication or permissions, altering the standard API response contract, and making structural changes to existing table relationships.
    *   **Strict prohibitions:** modifying already-applied Alembic migrations, placing business logic in routers or widgets, committing secrets to the repository, or weakening/skipping tests to force a pass.
*   **Testing and Visual QA Strategy:**
    1.  **Backend (`pytest` + `httpx`):** unit tests for business logic + integration tests against a test PostgreSQL DB covering `200`, `401`, `403`, and `422` responses.
    2.  **Frontend (`flutter test`):** unit tests for Riverpod providers + *widget tests* for key components.
    3.  **E2E and Visual QA (`Playwright` on Flutter Web):**
        *   Enable `SemanticsBinding.instance.ensureSemantics()` on web startup to expose the semantics tree to the DOM.
        *   Assign clear `Semantics(identifier: '...', label: '...')` or `Key` attributes to every relevant interactive element.
        *   Visual validation across two fixed *viewports*: mobile (`390x844`) and desktop (`1440x900`).
*   **Key repository commands:**
    *   **Infrastructure:** `docker compose up -d` / `docker compose down`
    *   **Backend:**
        *   Server: `uv run uvicorn app.main:app --reload --port 8000`
        *   Migrations: `uv run alembic upgrade head` and `uv run alembic revision --autogenerate -m "msg"`
        *   Seeders: `uv run python -m scripts.seed_exercises`
        *   Linter/Formatter: `uv run ruff check . --fix && uv run ruff format .`
        *   Tests: `uv run pytest`
    *   **Frontend:**
        *   Web run (fixed port): `flutter run -d chrome --web-port=8080`
        *   Linter/Formatter: `flutter analyze` and `dart format .`
        *   Tests: `flutter test`
    *   **E2E / Visual QA:** `npx playwright test` (in `/e2e`)

---

## 6. Security and Environment Variables

*   **Secrets management:** `.env.example` always synced in Git; `.env` excluded in `.gitignore`.
*   **Backend:** Mandatory environment variable validation on startup with `pydantic-settings` (DB, `JWT_SECRET_KEY`, token expiration times, and `CORS_ORIGINS`).
*   **Frontend:** Never include secrets in the client; inject public configuration only (`API_BASE_URL`) via `--dart-define-from-file=.env.json`.
*   **CORS policy (applies to Flutter Web):**
    *   **Development:** Fixed web port on `8080`, explicitly allowing `http://localhost:8080` and `http://127.0.0.1:8080` (no wildcard `*` when using `allow_credentials=True`).
    *   **Production:** Closed list of HTTPS origins injected via the `CORS_ORIGINS` variable.
