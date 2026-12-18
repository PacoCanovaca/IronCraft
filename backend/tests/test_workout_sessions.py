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


def test_workout_sessions_lifecycle_logs_and_ownership() -> None:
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
        email_a = f"sess-owner-{uuid.uuid4().hex[:8]}@example.com"
        email_b = f"sess-other-{uuid.uuid4().hex[:8]}@example.com"

        try:
            transport = httpx.ASGITransport(app=app)
            async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
                # 401 unauthenticated
                unauth = await client.get("/api/v1/workout-sessions")
                assert unauth.status_code == 401
                assert unauth.json()["error"]["code"] == "UNAUTHORIZED"

                # Register User A & User B
                reg_a = await client.post(
                    "/api/v1/auth/register",
                    json={"email": email_a, "password": "strong-password-123"},
                )
                reg_b = await client.post(
                    "/api/v1/auth/register",
                    json={"email": email_b, "password": "strong-password-123"},
                )
                assert reg_a.status_code == 201
                assert reg_b.status_code == 201
                headers_a = {
                    "Authorization": f"Bearer {reg_a.json()['data']['tokens']['access_token']}"
                }
                headers_b = {
                    "Authorization": f"Bearer {reg_b.json()['data']['tokens']['access_token']}"
                }

                # Grab seeded exercises
                ex_resp = await client.get("/api/v1/exercises", headers=headers_a)
                assert ex_resp.status_code == 200
                exercises = ex_resp.json()["data"]
                ex1_id = exercises[0]["id"]
                ex2_id = exercises[1]["id"]

                # 422 neither routine_id nor name
                bad_empty = await client.post(
                    "/api/v1/workout-sessions",
                    headers=headers_a,
                    json={},
                )
                assert bad_empty.status_code == 422

                # 422 non-existent exercise_id
                bad_ex = await client.post(
                    "/api/v1/workout-sessions",
                    headers=headers_a,
                    json={
                        "name": "Freestyle",
                        "logs": [{"exercise_id": str(uuid.uuid4()), "set_number": 1}],
                    },
                )
                assert bad_ex.status_code == 422
                assert bad_ex.json()["error"]["code"] == "EXERCISE_NOT_FOUND"

                # User A creates a routine with per-set set_details
                routine_resp = await client.post(
                    "/api/v1/routines",
                    headers=headers_a,
                    json={
                        "name": "Push Strength",
                        "blocks": [
                            {
                                "order_index": 0,
                                "name": "Main",
                                "grouping_type": "straight_set",
                                "timing_protocol": "fixed_rest",
                                "timing_config": {"rest_seconds": 90},
                                "exercises": [
                                    {
                                        "exercise_id": ex1_id,
                                        "order_index": 0,
                                        "sets": 2,
                                        "set_details": [
                                            {"reps": 8, "weight_kg": 80},
                                            {"reps": 6, "weight_kg": 85},
                                        ],
                                    }
                                ],
                            }
                        ],
                    },
                )
                assert routine_resp.status_code == 201
                routine_id = routine_resp.json()["data"]["id"]

                # 403 User B cannot start session from User A's routine
                hijack_start = await client.post(
                    "/api/v1/workout-sessions",
                    headers=headers_b,
                    json={"routine_id": routine_id},
                )
                assert hijack_start.status_code == 403
                assert hijack_start.json()["error"]["code"] == "FORBIDDEN"

                # 201 User A starts session from own routine -> auto-populates 2 set logs
                created = await client.post(
                    "/api/v1/workout-sessions",
                    headers=headers_a,
                    json={"routine_id": routine_id},
                )
                assert created.status_code == 201
                sess = created.json()["data"]
                session_id = sess["id"]
                assert sess["name"] == "Push Strength"
                assert sess["status"] == "in_progress"
                assert sess["completed_at"] is None
                assert len(sess["logs"]) == 2
                assert sess["logs"][0]["set_number"] == 1
                assert sess["logs"][0]["reps_completed"] == 8
                assert float(sess["logs"][0]["weight_kg"]) == 80.0
                assert sess["logs"][0]["rest_seconds"] == 90
                assert sess["logs"][0]["completed"] is False
                assert sess["logs"][1]["set_number"] == 2
                assert sess["logs"][1]["reps_completed"] == 6
                assert float(sess["logs"][1]["weight_kg"]) == 85.0
                first_log_id = sess["logs"][0]["id"]

                # 403 User B cannot GET, PATCH, DELETE, or touch logs of User A's session
                for method, path, kwargs in (
                    ("GET", f"/api/v1/workout-sessions/{session_id}", {}),
                    ("PATCH", f"/api/v1/workout-sessions/{session_id}", {"json": {"name": "X"}}),
                    (
                        "POST",
                        f"/api/v1/workout-sessions/{session_id}/logs",
                        {"json": {"exercise_id": ex2_id, "set_number": 1}},
                    ),
                    (
                        "PATCH",
                        f"/api/v1/workout-sessions/{session_id}/logs/{first_log_id}",
                        {"json": {"completed": True}},
                    ),
                    ("DELETE", f"/api/v1/workout-sessions/{session_id}/logs/{first_log_id}", {}),
                    ("DELETE", f"/api/v1/workout-sessions/{session_id}", {}),
                ):
                    resp = await client.request(method, path, headers=headers_b, **kwargs)
                    assert resp.status_code == 403
                    assert resp.json()["error"]["code"] == "FORBIDDEN"

                # 200 incrementally update single set log during workout
                patched_log = await client.patch(
                    f"/api/v1/workout-sessions/{session_id}/logs/{first_log_id}",
                    headers=headers_a,
                    json={"reps_completed": 9, "weight_kg": 82.5, "completed": True},
                )
                assert patched_log.status_code == 200
                log_data = patched_log.json()["data"]
                assert log_data["reps_completed"] == 9
                assert float(log_data["weight_kg"]) == 82.5
                assert log_data["completed"] is True

                # 201 append extra set log during workout
                added_log = await client.post(
                    f"/api/v1/workout-sessions/{session_id}/logs",
                    headers=headers_a,
                    json={
                        "exercise_id": ex2_id,
                        "order_index": 1,
                        "set_number": 1,
                        "reps_completed": 12,
                        "weight_kg": 20,
                        "completed": True,
                    },
                )
                assert added_log.status_code == 201
                extra_log_id = added_log.json()["data"]["id"]

                # 200 delete extra log
                del_log = await client.delete(
                    f"/api/v1/workout-sessions/{session_id}/logs/{extra_log_id}",
                    headers=headers_a,
                )
                assert del_log.status_code == 200

                # 200 complete session -> auto-sets completed_at & duration_seconds
                completed = await client.patch(
                    f"/api/v1/workout-sessions/{session_id}",
                    headers=headers_a,
                    json={"status": "completed", "notes": "Felt strong"},
                )
                assert completed.status_code == 200
                comp_data = completed.json()["data"]
                assert comp_data["status"] == "completed"
                assert comp_data["completed_at"] is not None
                assert comp_data["duration_seconds"] is not None
                assert comp_data["notes"] == "Felt strong"
                assert len(comp_data["logs"]) == 2

                # 201 completed session preserves order_index=0 across all sets of first exercise
                direct_completed = await client.post(
                    "/api/v1/workout-sessions",
                    headers=headers_a,
                    json={
                        "name": "Direct Completed",
                        "status": "completed",
                        "duration_seconds": 600,
                        "logs": [
                            {
                                "exercise_id": ex1_id,
                                "order_index": 0,
                                "set_number": 1,
                                "reps_completed": 10,
                                "weight_kg": 60,
                                "completed": True,
                            },
                            {
                                "exercise_id": ex1_id,
                                "order_index": 0,
                                "set_number": 2,
                                "reps_completed": 10,
                                "weight_kg": 65,
                                "completed": True,
                            },
                            {
                                "exercise_id": ex2_id,
                                "order_index": 1,
                                "set_number": 1,
                                "reps_completed": 10,
                                "completed": True,
                            },
                        ],
                    },
                )
                assert direct_completed.status_code == 201
                dc_logs = direct_completed.json()["data"]["logs"]
                assert [log["order_index"] for log in dc_logs] == [0, 0, 1]

                # 200 list sessions: User A sees 2, User B sees 0
                list_a = await client.get("/api/v1/workout-sessions", headers=headers_a)
                list_b = await client.get("/api/v1/workout-sessions", headers=headers_b)
                assert list_a.status_code == 200
                assert list_a.json()["meta"]["total"] == 2
                assert list_b.status_code == 200
                assert list_b.json()["meta"]["total"] == 0

                # 200 soft delete session -> subsequent GET returns 404
                deleted = await client.delete(
                    f"/api/v1/workout-sessions/{session_id}",
                    headers=headers_a,
                )
                assert deleted.status_code == 200

                after_del = await client.get(
                    f"/api/v1/workout-sessions/{session_id}",
                    headers=headers_a,
                )
                assert after_del.status_code == 404
                assert after_del.json()["error"]["code"] == "WORKOUT_SESSION_NOT_FOUND"
        finally:
            app.dependency_overrides.pop(get_db, None)
            async with test_session_maker() as cleanup_session:
                await cleanup_session.execute(
                    delete(User).where(User.email.in_([email_a, email_b]))
                )
                await cleanup_session.commit()
            await test_engine.dispose()

    asyncio.run(_scenario())
