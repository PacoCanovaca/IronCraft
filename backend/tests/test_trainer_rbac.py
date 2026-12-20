import asyncio
import uuid
from collections.abc import AsyncGenerator

import httpx
from sqlalchemy import delete, update
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.core.config import settings
from app.core.database import get_db
from app.main import app
from app.models.user import User, UserRole


def test_trainer_rbac_clients_groups_and_session_modes() -> None:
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
        email_user = f"std-user-{uuid.uuid4().hex[:8]}@example.com"
        email_t1 = f"trainer-1-{uuid.uuid4().hex[:8]}@example.com"
        email_t2 = f"trainer-2-{uuid.uuid4().hex[:8]}@example.com"
        email_admin = f"admin-{uuid.uuid4().hex[:8]}@example.com"

        try:
            transport = httpx.ASGITransport(app=app)
            async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
                # Register 4 accounts and promote roles in DB
                for email in (email_user, email_t1, email_t2, email_admin):
                    reg = await client.post(
                        "/api/v1/auth/register",
                        json={"email": email, "password": "strong-password-123"},
                    )
                    assert reg.status_code == 201

                async with test_session_maker() as db:
                    await db.execute(
                        update(User)
                        .where(User.email.in_([email_t1, email_t2]))
                        .values(role=UserRole.TRAINER)
                    )
                    await db.execute(
                        update(User)
                        .where(User.email == email_admin)
                        .values(role=UserRole.ADMIN)
                    )
                    await db.commit()

                async def _login(email: str) -> dict[str, str]:
                    r = await client.post(
                        "/api/v1/auth/login",
                        json={"email": email, "password": "strong-password-123"},
                    )
                    assert r.status_code == 200
                    return {
                        "Authorization": f"Bearer {r.json()['data']['tokens']['access_token']}"
                    }

                h_user = await _login(email_user)
                h_t1 = await _login(email_t1)
                h_t2 = await _login(email_t2)
                h_admin = await _login(email_admin)

                # Standard user is blocked (403) from /clients and /client-groups
                assert (await client.get("/api/v1/clients", headers=h_user)).status_code == 403
                assert (
                    await client.post(
                        "/api/v1/clients",
                        headers=h_user,
                        json={"name": "Blocked Client"},
                    )
                ).status_code == 403
                assert (
                    await client.get("/api/v1/client-groups", headers=h_user)
                ).status_code == 403

                # Standard user creates normal session automatically
                user_sess = await client.post(
                    "/api/v1/workout-sessions",
                    headers=h_user,
                    json={"name": "Solo Workout"},
                )
                assert user_sess.status_code == 201
                assert user_sess.json()["data"]["session_mode"] == "normal"

                # Trainer 1 creates 2 clients & 1 group with both clients
                c1_resp = await client.post(
                    "/api/v1/clients",
                    headers=h_t1,
                    json={
                        "name": "Maria Lopez",
                        "email": "maria@example.com",
                        "notes": "Knee care",
                    },
                )
                c2_resp = await client.post(
                    "/api/v1/clients",
                    headers=h_t1,
                    json={"name": "Carlos Ruiz"},
                )
                assert c1_resp.status_code == 201 and c2_resp.status_code == 201
                c1_id = c1_resp.json()["data"]["id"]
                c2_id = c2_resp.json()["data"]["id"]

                g_resp = await client.post(
                    "/api/v1/client-groups",
                    headers=h_t1,
                    json={
                        "name": "Morning Bootcamp",
                        "description": "6am HIIT crew",
                        "client_ids": [c1_id, c2_id],
                    },
                )
                assert g_resp.status_code == 201
                g_data = g_resp.json()["data"]
                g_id = g_data["id"]
                assert len(g_data["clients"]) == 2

                # Standard user blocked (403) from personal_training / group_training sessions
                assert (
                    await client.post(
                        "/api/v1/workout-sessions",
                        headers=h_user,
                        json={
                            "name": "Hijack PT",
                            "session_mode": "personal_training",
                            "client_id": c1_id,
                        },
                    )
                ).status_code == 403

                # 422 validation errors on mismatched mode/IDs
                assert (
                    await client.post(
                        "/api/v1/workout-sessions",
                        headers=h_t1,
                        json={"name": "Missing client", "session_mode": "personal_training"},
                    )
                ).status_code == 422
                assert (
                    await client.post(
                        "/api/v1/workout-sessions",
                        headers=h_t1,
                        json={"name": "Missing group", "session_mode": "group_training"},
                    )
                ).status_code == 422
                assert (
                    await client.post(
                        "/api/v1/workout-sessions",
                        headers=h_t1,
                        json={"name": "Extra client", "session_mode": "normal", "client_id": c1_id},
                    )
                ).status_code == 422

                # Trainer 1 creates personal_training & group_training sessions
                pt_sess = await client.post(
                    "/api/v1/workout-sessions",
                    headers=h_t1,
                    json={
                        "name": "Maria Lower Body",
                        "session_mode": "personal_training",
                        "client_id": c1_id,
                    },
                )
                assert pt_sess.status_code == 201
                assert pt_sess.json()["data"]["session_mode"] == "personal_training"
                assert pt_sess.json()["data"]["client"]["id"] == c1_id

                grp_sess = await client.post(
                    "/api/v1/workout-sessions",
                    headers=h_t1,
                    json={
                        "name": "Bootcamp Metcon",
                        "session_mode": "group_training",
                        "group_id": g_id,
                    },
                )
                assert grp_sess.status_code == 201
                assert grp_sess.json()["data"]["session_mode"] == "group_training"
                assert grp_sess.json()["data"]["group"]["id"] == g_id

                # Trainer 2 cannot access Trainer 1's client, group, or assign them (403)
                assert (
                    await client.get(f"/api/v1/clients/{c1_id}", headers=h_t2)
                ).status_code == 403
                assert (
                    await client.patch(
                        f"/api/v1/client-groups/{g_id}",
                        headers=h_t2,
                        json={"name": "Stolen"},
                    )
                ).status_code == 403
                assert (
                    await client.post(
                        "/api/v1/workout-sessions",
                        headers=h_t2,
                        json={
                            "name": "Unauthorized PT",
                            "session_mode": "personal_training",
                            "client_id": c1_id,
                        },
                    )
                ).status_code == 403

                # Admin CAN read Trainer 1's client & group (200)
                assert (
                    await client.get(f"/api/v1/clients/{c1_id}", headers=h_admin)
                ).status_code == 200
                assert (
                    await client.get(f"/api/v1/client-groups/{g_id}", headers=h_admin)
                ).status_code == 200

                # Trainer 1 updates group members (only c1) and soft-deletes c2
                upd_g = await client.patch(
                    f"/api/v1/client-groups/{g_id}",
                    headers=h_t1,
                    json={"client_ids": [c1_id]},
                )
                assert upd_g.status_code == 200
                assert len(upd_g.json()["data"]["clients"]) == 1

                del_c2 = await client.delete(f"/api/v1/clients/{c2_id}", headers=h_t1)
                assert del_c2.status_code == 200
                assert (
                    await client.get(f"/api/v1/clients/{c2_id}", headers=h_t1)
                ).status_code == 404
        finally:
            app.dependency_overrides.pop(get_db, None)
            async with test_session_maker() as cleanup_session:
                await cleanup_session.execute(
                    delete(User).where(
                        User.email.in_([email_user, email_t1, email_t2, email_admin])
                    )
                )
                await cleanup_session.commit()
            await test_engine.dispose()

    asyncio.run(_scenario())
