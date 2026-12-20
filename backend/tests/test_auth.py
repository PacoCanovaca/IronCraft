import asyncio
import uuid
from collections.abc import AsyncGenerator

import httpx
import pytest
from sqlalchemy import delete
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.deps import require_roles
from app.core.config import settings
from app.core.database import get_db
from app.core.exceptions import AppError
from app.core.security import hash_password
from app.main import app
from app.models.refresh_token import RefreshToken
from app.models.user import User, UserRole


async def _run_with_client(coro_fn) -> None:
    test_engine = create_async_engine(settings.database_url, pool_pre_ping=True)
    test_session_maker = async_sessionmaker(
        test_engine,
        class_=AsyncSession,
        expire_on_commit=False,
    )

    async def _override_get_db() -> AsyncGenerator[AsyncSession, None]:
        async with test_session_maker() as session:
            yield session

    app.dependency_overrides[get_db] = _override_get_db
    created_emails: list[str] = []
    try:
        transport = httpx.ASGITransport(app=app)
        async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
            await coro_fn(client, test_session_maker, created_emails)
    finally:
        app.dependency_overrides.pop(get_db, None)
        if created_emails:
            async with test_session_maker() as cleanup_session:
                await cleanup_session.execute(delete(User).where(User.email.in_(created_emails)))
                await cleanup_session.commit()
        await test_engine.dispose()


def test_register_login_me_and_refresh_rotation() -> None:
    async def _scenario(
        client: httpx.AsyncClient,
        session_maker: async_sessionmaker[AsyncSession],
        created_emails: list[str],
    ) -> None:
        email = f"athlete-{uuid.uuid4().hex[:8]}@example.com"
        created_emails.append(email)

        # Register -> 201
        reg = await client.post(
            "/api/v1/auth/register",
            json={"email": email, "password": "strong-password-123", "full_name": "Alex"},
        )
        assert reg.status_code == 201
        reg_body = reg.json()
        assert reg_body["meta"] == {}
        assert reg_body["data"]["user"]["email"] == email
        assert reg_body["data"]["user"]["role"] == "user"
        first_access = reg_body["data"]["tokens"]["access_token"]
        first_refresh = reg_body["data"]["tokens"]["refresh_token"]

        # Verify refresh token is stored hashed (never raw)
        async with session_maker() as session:
            stored = await session.execute(
                RefreshToken.__table__.select().where(
                    RefreshToken.user_id == uuid.UUID(reg_body["data"]["user"]["id"])
                )
            )
            row = stored.mappings().one()
            assert row["token_hash"] != first_refresh
            assert len(row["token_hash"]) == 64

        # Duplicate register -> 409
        dup = await client.post(
            "/api/v1/auth/register",
            json={"email": email.upper(), "password": "strong-password-123"},
        )
        assert dup.status_code == 409
        assert dup.json()["error"]["code"] == "EMAIL_ALREADY_EXISTS"

        # /me with valid access token -> 200
        me_ok = await client.get(
            "/api/v1/auth/me",
            headers={"Authorization": f"Bearer {first_access}"},
        )
        assert me_ok.status_code == 200
        assert me_ok.json()["data"]["email"] == email

        # /me without token -> 401
        me_unauth = await client.get("/api/v1/auth/me")
        assert me_unauth.status_code == 401
        assert me_unauth.json()["error"]["code"] == "UNAUTHORIZED"

        # Login with wrong password -> 401
        bad_login = await client.post(
            "/api/v1/auth/login",
            json={"email": email, "password": "wrong-password"},
        )
        assert bad_login.status_code == 401
        assert bad_login.json()["error"]["code"] == "INVALID_CREDENTIALS"

        # Login with valid password -> 200
        good_login = await client.post(
            "/api/v1/auth/login",
            json={"email": email, "password": "strong-password-123"},
        )
        assert good_login.status_code == 200
        assert good_login.json()["data"]["user"]["email"] == email

        # Refresh token rotation -> 200
        refreshed = await client.post(
            "/api/v1/auth/refresh",
            json={"refresh_token": first_refresh},
        )
        assert refreshed.status_code == 200
        new_refresh = refreshed.json()["data"]["refresh_token"]
        assert new_refresh != first_refresh

        # Reusing revoked refresh token -> 401
        reused = await client.post(
            "/api/v1/auth/refresh",
            json={"refresh_token": first_refresh},
        )
        assert reused.status_code == 401
        assert reused.json()["error"]["code"] == "INVALID_REFRESH_TOKEN"

    asyncio.run(_run_with_client(_scenario))


def test_register_validation_error_envelope() -> None:
    async def _scenario(
        client: httpx.AsyncClient,
        _session_maker: async_sessionmaker[AsyncSession],
        _created_emails: list[str],
    ) -> None:
        resp = await client.post(
            "/api/v1/auth/register",
            json={"email": "not-an-email", "password": "short"},
        )
        assert resp.status_code == 422
        body = resp.json()
        assert body["error"]["code"] == "VALIDATION_ERROR"
        assert len(body["error"]["details"]) >= 2

    asyncio.run(_run_with_client(_scenario))


def test_role_guard_allows_admin_and_forbids_user() -> None:
    guard = require_roles(UserRole.ADMIN)
    standard_user = User(
        email="user@example.com",
        hashed_password=hash_password("password123"),
        role=UserRole.USER,
        is_active=True,
    )
    admin_user = User(
        email="admin@example.com",
        hashed_password=hash_password("password123"),
        role=UserRole.ADMIN,
        is_active=True,
    )

    with pytest.raises(AppError) as exc_info:
        asyncio.run(guard(standard_user))
    assert exc_info.value.status_code == 403
    assert exc_info.value.code == "FORBIDDEN"

    allowed = asyncio.run(guard(admin_user))
    assert allowed.role == UserRole.ADMIN


def test_forgot_and_reset_password_flow() -> None:
    async def _scenario(
        client: httpx.AsyncClient,
        _session_maker: async_sessionmaker[AsyncSession],
        created_emails: list[str],
    ) -> None:
        email = f"reset-{uuid.uuid4().hex[:8]}@example.com"
        created_emails.append(email)

        reg = await client.post(
            "/api/v1/auth/register",
            json={"email": email, "password": "old-password-123"},
        )
        assert reg.status_code == 201
        old_refresh = reg.json()["data"]["tokens"]["refresh_token"]

        # Non-existent email still returns 200 without leaking user existence
        unknown = await client.post(
            "/api/v1/auth/forgot-password",
            json={"email": "nobody-here@example.com"},
        )
        assert unknown.status_code == 200
        assert unknown.json()["meta"] == {}

        # Existing email returns 200 and dev reset link
        forgot = await client.post(
            "/api/v1/auth/forgot-password",
            json={"email": email},
        )
        assert forgot.status_code == 200
        reset_url = forgot.json()["meta"]["dev_reset_url"]
        raw_token = reset_url.split("token=")[1]

        # Reset password -> 200
        reset = await client.post(
            "/api/v1/auth/reset-password",
            json={"token": raw_token, "new_password": "new-password-456"},
        )
        assert reset.status_code == 200

        # Reusing token -> 400
        reused = await client.post(
            "/api/v1/auth/reset-password",
            json={"token": raw_token, "new_password": "another-password-789"},
        )
        assert reused.status_code == 400
        assert reused.json()["error"]["code"] == "INVALID_RESET_TOKEN"

        # Old refresh token revoked -> 401
        refresh_old = await client.post(
            "/api/v1/auth/refresh",
            json={"refresh_token": old_refresh},
        )
        assert refresh_old.status_code == 401

        # Old password fails, new password succeeds
        old_login = await client.post(
            "/api/v1/auth/login",
            json={"email": email, "password": "old-password-123"},
        )
        assert old_login.status_code == 401

        new_login = await client.post(
            "/api/v1/auth/login",
            json={"email": email, "password": "new-password-456"},
        )
        assert new_login.status_code == 200

    asyncio.run(_run_with_client(_scenario))


def test_register_allows_trainer_role_and_rejects_admin() -> None:
    async def _scenario(
        client: httpx.AsyncClient,
        session_maker: async_sessionmaker[AsyncSession],
        created_emails: list[str],
    ) -> None:
        del session_maker
        trainer_email = f"coach-{uuid.uuid4().hex[:8]}@example.com"
        admin_email = f"admin-{uuid.uuid4().hex[:8]}@example.com"
        created_emails.extend([trainer_email, admin_email])

        trainer_reg = await client.post(
            "/api/v1/auth/register",
            json={
                "email": trainer_email,
                "password": "strong-password-123",
                "full_name": "Coach Sam",
                "role": "trainer",
            },
        )
        assert trainer_reg.status_code == 201
        assert trainer_reg.json()["data"]["user"]["role"] == "trainer"

        admin_reg = await client.post(
            "/api/v1/auth/register",
            json={
                "email": admin_email,
                "password": "strong-password-123",
                "role": "admin",
            },
        )
        assert admin_reg.status_code == 422

    asyncio.run(_run_with_client(_scenario))
