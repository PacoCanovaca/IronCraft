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


def test_dashboard_summary_top_exercises_and_recent_routines() -> None:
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
        email_a = f"dash-a-{uuid.uuid4().hex[:8]}@example.com"
        email_b = f"dash-b-{uuid.uuid4().hex[:8]}@example.com"

        try:
            transport = httpx.ASGITransport(app=app)
            async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
                # 401 unauthenticated
                unauth = await client.get("/api/v1/dashboard/summary")
                assert unauth.status_code == 401

                # Register User A & User B
                reg_a = await client.post(
                    "/api/v1/auth/register",
                    json={"email": email_a, "password": "strong-password-123"},
                )
                reg_b = await client.post(
                    "/api/v1/auth/register",
                    json={"email": email_b, "password": "strong-password-123"},
                )
                headers_a = {
                    "Authorization": f"Bearer {reg_a.json()['data']['tokens']['access_token']}"
                }
                headers_b = {
                    "Authorization": f"Bearer {reg_b.json()['data']['tokens']['access_token']}"
                }

                # Empty summary for new user
                empty = await client.get("/api/v1/dashboard/summary", headers=headers_a)
                assert empty.status_code == 200
                assert empty.json()["data"]["top_exercises"] == []
                assert empty.json()["data"]["recent_routines"] == []

                # Grab 2 exercises
                ex_resp = await client.get("/api/v1/exercises", headers=headers_a)
                ex1 = ex_resp.json()["data"][0]["id"]
                ex2 = ex_resp.json()["data"][1]["id"]

                # Create 2 routines for User A
                r1 = await client.post(
                    "/api/v1/routines",
                    headers=headers_a,
                    json={"name": "Routine One", "blocks": []},
                )
                r2 = await client.post(
                    "/api/v1/routines",
                    headers=headers_a,
                    json={"name": "Routine Two", "blocks": []},
                )
                assert r1.status_code == 201 and r2.status_code == 201
                r1_id = r1.json()["data"]["id"]

                # Log 2 completed sessions for ex1 (on Routine One) and 1 for ex2
                for _ in range(2):
                    s = await client.post(
                        "/api/v1/workout-sessions",
                        headers=headers_a,
                        json={
                            "routine_id": r1_id,
                            "name": "Routine One",
                            "status": "completed",
                            "duration_seconds": 300,
                            "logs": [
                                {
                                    "exercise_id": ex1,
                                    "order_index": 0,
                                    "set_number": 1,
                                    "reps_completed": 10,
                                    "completed": True,
                                },
                                {
                                    "exercise_id": ex1,
                                    "order_index": 0,
                                    "set_number": 2,
                                    "reps_completed": 10,
                                    "completed": True,
                                },
                            ],
                        },
                    )
                    assert s.status_code == 201

                s2 = await client.post(
                    "/api/v1/workout-sessions",
                    headers=headers_a,
                    json={
                        "name": "Solo Session",
                        "status": "completed",
                        "duration_seconds": 200,
                        "logs": [
                            {
                                "exercise_id": ex2,
                                "order_index": 0,
                                "set_number": 1,
                                "reps_completed": 12,
                                "completed": True,
                            }
                        ],
                    },
                )
                assert s2.status_code == 201

                # User A summary: ex1 ranked #1 (2 sessions, 4 sets), ex2 #2 (1 session, 1 set)
                summary_a = await client.get("/api/v1/dashboard/summary", headers=headers_a)
                assert summary_a.status_code == 200
                data_a = summary_a.json()["data"]
                assert len(data_a["top_exercises"]) == 2
                assert data_a["top_exercises"][0]["exercise_id"] == ex1
                assert data_a["top_exercises"][0]["sessions_count"] == 2
                assert data_a["top_exercises"][0]["completed_sets_count"] == 4
                assert data_a["top_exercises"][1]["exercise_id"] == ex2
                assert data_a["top_exercises"][1]["sessions_count"] == 1
                assert len(data_a["recent_routines"]) == 2
                # Routine One was executed most recently -> ranked first
                assert data_a["recent_routines"][0]["id"] == r1_id

                # User B sees empty summary (strict user isolation)
                summary_b = await client.get("/api/v1/dashboard/summary", headers=headers_b)
                assert summary_b.status_code == 200
                assert summary_b.json()["data"]["top_exercises"] == []
                assert summary_b.json()["data"]["recent_routines"] == []
        finally:
            app.dependency_overrides.pop(get_db, None)
            async with test_session_maker() as cleanup_session:
                await cleanup_session.execute(
                    delete(User).where(User.email.in_([email_a, email_b]))
                )
                await cleanup_session.commit()
            await test_engine.dispose()

    asyncio.run(_scenario())
