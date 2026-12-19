import asyncio
import uuid
from collections.abc import AsyncGenerator

import httpx
from sqlalchemy import delete
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.core.config import settings
from app.core.database import get_db
from app.main import app
from app.models.user import User


def test_profile_update_change_password_and_logout_revocation() -> None:
    async def _scenario() -> None:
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
        email_1 = f"prof-1-{uuid.uuid4().hex[:8]}@example.com"
        email_1_new = f"prof-1-new-{uuid.uuid4().hex[:8]}@example.com"
        email_2 = f"prof-2-{uuid.uuid4().hex[:8]}@example.com"

        try:
            transport = httpx.ASGITransport(app=app)
            async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
                # 401 unauthenticated
                unauth_me = await client.patch("/api/v1/users/me", json={"full_name": "X"})
                assert unauth_me.status_code == 401
                assert (await client.post("/api/v1/auth/logout")).status_code == 401

                # Register User 1 & User 2
                reg_1 = await client.post(
                    "/api/v1/auth/register",
                    json={
                        "email": email_1,
                        "password": "initial-password-123",
                        "full_name": "Alex Initial",
                    },
                )
                reg_2 = await client.post(
                    "/api/v1/auth/register",
                    json={"email": email_2, "password": "other-password-123"},
                )
                assert reg_1.status_code == 201 and reg_2.status_code == 201
                tokens_1 = reg_1.json()["data"]["tokens"]
                headers_1 = {"Authorization": f"Bearer {tokens_1['access_token']}"}

                # 409 conflict updating email to User 2's email
                conflict = await client.patch(
                    "/api/v1/users/me",
                    headers=headers_1,
                    json={"email": email_2},
                )
                assert conflict.status_code == 409
                assert conflict.json()["error"]["code"] == "EMAIL_ALREADY_EXISTS"

                # 200 update full_name & email
                updated = await client.patch(
                    "/api/v1/users/me",
                    headers=headers_1,
                    json={"full_name": "Alex Updated", "email": email_1_new},
                )
                assert updated.status_code == 200
                assert updated.json()["data"]["full_name"] == "Alex Updated"
                assert updated.json()["data"]["email"] == email_1_new

                # 400 wrong current password
                wrong_pw = await client.post(
                    "/api/v1/users/me/change-password",
                    headers=headers_1,
                    json={
                        "current_password": "wrong-password",
                        "new_password": "brand-new-password-123",
                    },
                )
                assert wrong_pw.status_code == 400
                assert wrong_pw.json()["error"]["code"] == "INVALID_CURRENT_PASSWORD"

                # 200 change password
                ok_pw = await client.post(
                    "/api/v1/users/me/change-password",
                    headers=headers_1,
                    json={
                        "current_password": "initial-password-123",
                        "new_password": "brand-new-password-123",
                    },
                )
                assert ok_pw.status_code == 200

                # Old access token is immediately revoked server-side (401)
                me_with_old_token = await client.get("/api/v1/auth/me", headers=headers_1)
                assert me_with_old_token.status_code == 401
                assert me_with_old_token.json()["error"]["code"] == "INVALID_TOKEN"

                # Login with new password & email succeeds
                relogin = await client.post(
                    "/api/v1/auth/login",
                    json={"email": email_1_new, "password": "brand-new-password-123"},
                )
                assert relogin.status_code == 200
                new_tokens = relogin.json()["data"]["tokens"]
                new_headers = {"Authorization": f"Bearer {new_tokens['access_token']}"}

                # 200 logout revokes refresh token -> subsequent /auth/refresh fails 401
                logout_resp = await client.post(
                    "/api/v1/auth/logout",
                    headers=new_headers,
                    json={"refresh_token": new_tokens["refresh_token"]},
                )
                assert logout_resp.status_code == 200

                refresh_after = await client.post(
                    "/api/v1/auth/refresh",
                    json={"refresh_token": new_tokens["refresh_token"]},
                )
                assert refresh_after.status_code == 401
        finally:
            app.dependency_overrides.pop(get_db, None)
            async with test_session_maker() as cleanup_session:
                await cleanup_session.execute(
                    delete(User).where(User.email.in_([email_1, email_1_new, email_2]))
                )
                await cleanup_session.commit()
            await test_engine.dispose()

    asyncio.run(_scenario())
