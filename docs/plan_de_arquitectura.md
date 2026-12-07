# Plan de Arquitectura — Aplicación Multiplataforma de Gestión de Entrenamientos

## Visión general y alcance

*   **Tipo de producto:** Aplicación multiplataforma (**Web, Android e iOS**) para gestión y ejecución de entrenamientos con base de datos de ejercicios y sistema de usuarios.
*   **Fase 1 (Manual — MVP):**
    *   Catálogo global de ejercicios de solo lectura para usuarios estándar.
    *   Gestión completa (CRUD) y ejecución de rutinas y sesiones por usuario.
    *   Soporte para tipos de agrupación de ejercicios: *Straight sets*, superseries (*supersets*) y circuitos (*circuits*).
    *   Soporte para protocolos de tiempo y descanso: descansos concretos, EMOM, AMRAP, tiempo mínimo y Tabata.
    *   Configuración por ejercicio de series, repeticiones y pesos.
*   **Fase 2 (Futuro — Automatización con IA):**
    *   Generación automática de entrenamientos desde el backend (Python/FastAPI) basada en preferencias del usuario, parámetros de entrenamiento y ejercicios seleccionados.

---

## 1. Estructura del repositorio y entorno

*   **Organización:** Monorepo único (`/frontend`, `/backend`, `/e2e`, `/docs`).
*   **Stack y versiones:**

| Capa | Tecnología | Versión / Herramienta | Notas |
|---|---|---|---|
| **Cliente** | Flutter / Dart | Última estable **3.x** | Versión fijada en el repositorio con **FVM**. |
| **Backend** | Python + FastAPI | **Python 3.12** (o 3.13) + FastAPI `0.115+` | Python 3.12 priorizado por compatibilidad con ecosistema IA/ML. |
| **Gestor Python** | `uv` | Última estable | Gestión unificada de entorno virtual, dependencias y ejecución. |
| **ORM / Migraciones** | SQLAlchemy + Alembic | **SQLAlchemy 2.0+** (`async` + `asyncpg`) | Estilo declarativo tipado (`Mapped[...]`) y **Pydantic v2**. |
| **Base de Datos** | PostgreSQL | **PostgreSQL 16 o 17** | Opción de migrar a imagen `pgvector/pgvector:pg16` en Fase 2. |

*   **Entorno local híbrido:**
    *   **Docker Compose:** PostgreSQL (y futuros servicios auxiliares como Redis o colas para tareas de IA).
    *   **Nativo en máquina local:** Flutter (acceso directo a Chrome, emuladores y *hot reload*) y FastAPI vía `uv run uvicorn`. Se incluirá un `Dockerfile` en `/backend` para CI y despliegue.

---

## 2. Arquitectura del Backend y Contrato de API

*   **Patrón interno (Arquitectura por capas):**
    1.  `api/v1/` (Routers): recepción HTTP, inyección de dependencias y delegación al servicio. Sin lógica de negocio.
    2.  `schemas/` (DTOs con Pydantic v2): validación estricta de entrada, tipado y serialización de salida.
    3.  `services/`: lógica de negocio, validaciones de dominio y futura orquestación de IA.
    4.  `repositories/`: acceso a datos contra PostgreSQL mediante SQLAlchemy.
    5.  `models/`: entidades ORM.
*   **Validación previa al servicio:** Combinación de **esquemas Pydantic v2** (validación estructural y de tipos) y **Dependencias de FastAPI (`Depends()`)** para validaciones contextuales o de base de datos antes de entrar en el servicio.
*   **Contrato API REST:**
    *   Versionado en ruta: `/api/v1/...`
    *   Respuesta estándar de éxito:
        ```json
        { "data": {}, "meta": {} }
        ```
    *   Respuesta estándar de error:
        ```json
        { "error": { "code": "ERROR_CODE", "message": "...", "details": [] } }
        ```
*   **Autenticación y Autorización:**
    *   **JWT Bearer Tokens:** Access Token de corta duración (15–30 min) + Refresh Token de larga duración (7–30 días), guardado hasheado en PostgreSQL y almacenado de forma segura en cliente (`flutter_secure_storage`).
    *   **Modelo de permisos (RBAC ligero + Ownership):**
        *   `user`: únicamente lectura del catálogo global de ejercicios (sin creación de ejercicios propios en esta fase) y CRUD completo sobre sus propias rutinas y sesiones.
        *   `admin`: control total sobre el catálogo global de ejercicios y administración del sistema.
        *   **Ownership:** todo servicio que consulte, edite o elimine rutinas o sesiones valida `resource.user_id == current_user.id`, devolviendo `403 Forbidden` (o `404`) si no coincide.

---

## 3. Base de Datos y Persistencia

*   **Tarea fundacional obligatoria antes de modelar entidades:** Crear la clase base **`BaseModelMixin`** en SQLAlchemy que inyecte automáticamente en todas las tablas:
    *   `id`: clave primaria `UUID` (recomendado **UUIDv7** para rendimiento de índices B-Tree).
    *   `created_at`: `DateTime(timezone=True)` en **UTC**.
    *   `updated_at`: `DateTime(timezone=True)` en **UTC**.
    *   `deleted_at`: `DateTime(timezone=True)` en **UTC** para *soft deletes* obligatorios.
*   **Migraciones y Seeders:**
    *   Prohibido alterar el esquema manualmente; todo cambio pasa por **Alembic** (`alembic revision --autogenerate`).
    *   Seeder idempotente (`scripts/seed_exercises.py`) nutrido desde un JSON estructurado para poblar el catálogo global inicial de ejercicios.
*   **Jerarquía prevista del dominio de entrenamientos:**
    *   `routines` -> `workout_blocks` (tipo de agrupación, protocolo de tiempo y campo `JSONB` para parámetros específicos de EMOM, AMRAP, Tabata o descansos) -> `block_exercises` (referencia al ejercicio, orden, series, repeticiones y peso).

---

## 4. Frontend y Estrategia Multiplataforma

*   **Base de código única:** Flutter para Web, Android e iOS consumiendo la misma API REST.
*   **Sistema de diseño y estilos:** Sistema centralizado de **Design Tokens** en Dart (`AppColors`, `AppSpacing`, `AppRadius`, `AppTypography`) conectado a `ThemeData` y `ThemeExtension` (descartado Tailwind CSS al no aplicar al motor gráfico de Flutter).
*   **Gestión de estado con Riverpod (v2/v3):**
    *   **Estado del servidor:** Providers asíncronos (`AsyncNotifierProvider` / `FutureProvider`) conectados a los repositorios HTTP para gestionar caché, estados `loading`/`data`/`error` e invalidaciones (`ref.invalidate(...)`) tras mutaciones.
    *   **Estado global de UI:** Providers síncronos ligeros (`NotifierProvider`) para sesión autenticada, tema visual, filtros activos y estado del temporizador durante entrenamientos en curso.
*   **Enrutamiento:** `go_router` con soporte para URLs limpias en Web, *deep linking* en móvil y redirecciones por estado de autenticación.
*   **Capa de cliente HTTP:** Instancia única y centralizada de **`Dio`** con dos interceptores:
    *   `AuthInterceptor`: inyecta `Authorization: Bearer <token>` y gestiona el refresco automático ante respuestas `401`.
    *   `ErrorInterceptor`: transforma el JSON estándar de error de FastAPI en excepciones tipadas de Dart.

---

## 5. Reglas operativas, Testing y Comandos (base para el futuro `Agents.md`)

*   **Idioma:** Código, commits, tablas, endpoints y textos iniciales de la UI en **inglés**, centralizando los textos visibles en archivos `.arb` o un mapa de strings (sin literales sueltos en widgets).
*   **Convenciones de nombrado:**

| Elemento | Flutter / Dart | Python (FastAPI) | PostgreSQL |
|---|---|---|---|
| **Archivos y carpetas** | `snake_case.dart` | `snake_case.py` | — |
| **Clases / Schemas / Widgets** | `PascalCase` | `PascalCase` | — |
| **Variables / Funciones / Métodos** | `camelCase` | `snake_case` | — |
| **Constantes** | `lowerCamelCase` | `UPPER_SNAKE_CASE` | — |
| **Tablas y columnas** | — | — | `snake_case` (tablas en plural) |
| **Endpoints REST** | — | `kebab-case` (plural) | — |

*   **Niveles de autonomía del agente:**
    *   **Autonomía total:** pantallas, widgets, endpoints CRUD, servicios, repositorios, tests, seeders, refactorizaciones locales y correcciones de linting o Visual QA.
    *   **Consultar antes de ejecutar:** instalación de nuevas dependencias (`pubspec.yaml` / `pyproject.toml`), cambios en autenticación o permisos, alteración del contrato estándar de respuesta de la API y cambios estructurales en relaciones de tablas existentes.
    *   **Prohibiciones estrictas:** modificar migraciones de Alembic ya aplicadas, colocar lógica de negocio en routers o widgets, subir secretos al repositorio o debilitar/saltar tests para forzar un aprobado.
*   **Estrategia de Testing y Visual QA:**
    1.  **Backend (`pytest` + `httpx`):** tests unitarios de lógica de negocio + tests de integración contra PostgreSQL de test cubriendo respuestas `200`, `401`, `403` y `422`.
    2.  **Frontend (`flutter test`):** tests unitarios de providers Riverpod + *widget tests* de componentes clave.
    3.  **E2E y Visual QA (`Playwright` sobre Flutter Web):**
        *   Activar `SemanticsBinding.instance.ensureSemantics()` en el arranque web para exponer el árbol semántico al DOM.
        *   Asignar `Semantics(identifier: '...', label: '...')` o `Key` claros a cada elemento interactivo relevante.
        *   Validación visual en dos *viewports* fijos: móvil (`390x844`) y escritorio (`1440x900`).
*   **Comandos clave del repositorio:**
    *   **Infraestructura:** `docker compose up -d` / `docker compose down`
    *   **Backend:**
        *   Servidor: `uv run uvicorn app.main:app --reload --port 8000`
        *   Migraciones: `uv run alembic upgrade head` y `uv run alembic revision --autogenerate -m "msg"`
        *   Seeders: `uv run python -m scripts.seed_exercises`
        *   Linter/Formato: `uv run ruff check . --fix && uv run ruff format .`
        *   Tests: `uv run pytest`
    *   **Frontend:**
        *   Ejecución Web (puerto fijo): `flutter run -d chrome --web-port=8080`
        *   Linter/Formato: `flutter analyze` y `dart format .`
        *   Tests: `flutter test`
    *   **E2E / Visual QA:** `npx playwright test` (en `/e2e`)

---

## 6. Seguridad y Variables de Entorno

*   **Control de secretos:** `.env.example` siempre sincronizado en Git; `.env` excluido en `.gitignore`.
*   **Backend:** Validación obligatoria de variables de entorno al arranque con `pydantic-settings` (BD, `JWT_SECRET_KEY`, tiempos de expiración y `CORS_ORIGINS`).
*   **Frontend:** Prohibido incluir secretos en el cliente; únicamente configuración pública (`API_BASE_URL`) inyectada mediante `--dart-define-from-file=.env.json`.
*   **Política CORS (aplica a Flutter Web):**
    *   **Desarrollo:** Puerto web fijo en `8080`, autorizando explícitamente `http://localhost:8080` y `http://127.0.0.1:8080` (sin wildcard `*` si se usa `allow_credentials=True`).
    *   **Producción:** Lista cerrada de orígenes HTTPS inyectada mediante la variable `CORS_ORIGINS`.