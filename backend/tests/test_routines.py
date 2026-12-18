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


def test_routines_crud_protocols_and_ownership() -> None:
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
        email_a = f"owner-{uuid.uuid4().hex[:8]}@example.com"
        email_b = f"other-{uuid.uuid4().hex[:8]}@example.com"

        try:
            transport = httpx.ASGITransport(app=app)
            async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
                # 401 unauthenticated
                unauth = await client.get("/api/v1/routines")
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

                # Fetch a real seeded exercise ID to attach in workout_blocks
                ex_resp = await client.get("/api/v1/exercises", headers=headers_a)
                assert ex_resp.status_code == 200
                exercises_list = ex_resp.json()["data"]
                squat_id = exercises_list[0]["id"]
                second_ex_id = exercises_list[1]["id"]

                # 422 non-existent exercise_id
                missing_ex = await client.post(
                    "/api/v1/routines",
                    headers=headers_a,
                    json={
                        "name": "Missing Exercise Routine",
                        "blocks": [
                            {
                                "grouping_type": "straight_set",
                                "timing_protocol": "fixed_rest",
                                "timing_config": {"rest_seconds": 60},
                                "exercises": [
                                    {
                                        "exercise_id": str(uuid.uuid4()),
                                        "sets": 3,
                                        "reps": 10,
                                    }
                                ],
                            }
                        ],
                    },
                )
                assert missing_ex.status_code == 422
                assert missing_ex.json()["error"]["code"] == "EXERCISE_NOT_FOUND"

                # 422 invalid timing_config (extra / missing keys for protocol)
                bad_cfg = await client.post(
                    "/api/v1/routines",
                    headers=headers_a,
                    json={
                        "name": "Bad Config Routine",
                        "blocks": [
                            {
                                "grouping_type": "straight_set",
                                "timing_protocol": "fixed_rest",
                                "timing_config": {"rest_seconds": 90, "rounds": 8},
                            }
                        ],
                    },
                )
                assert bad_cfg.status_code == 422
                assert bad_cfg.json()["error"]["code"] == "VALIDATION_ERROR"

                # 422 EMOM/Tabata total sets exceeding protocol budget
                bad_tabata_sets = await client.post(
                    "/api/v1/routines",
                    headers=headers_a,
                    json={
                        "name": "Overbooked Tabata",
                        "blocks": [
                            {
                                "grouping_type": "circuit",
                                "timing_protocol": "tabata",
                                "timing_config": {
                                    "work_seconds": 20,
                                    "rest_seconds": 10,
                                    "rounds": 4,
                                },
                                "exercises": [
                                    {"exercise_id": squat_id, "sets": 3, "reps": 10},
                                    {"exercise_id": second_ex_id, "sets": 2, "reps": 10},
                                ],
                            }
                        ],
                    },
                )
                assert bad_tabata_sets.status_code == 422
                assert bad_tabata_sets.json()["error"]["code"] == "VALIDATION_ERROR"

                # 201 create routine with all 5 protocols & 3 grouping types
                created = await client.post(
                    "/api/v1/routines",
                    headers=headers_a,
                    json={
                        "name": "Hybrid Conditioning",
                        "description": "Strength + metcon blocks",
                        "blocks": [
                            {
                                "order_index": 0,
                                "name": "Strength",
                                "grouping_type": "straight_set",
                                "timing_protocol": "fixed_rest",
                                "timing_config": {"rest_seconds": 90},
                                "exercises": [
                                    {
                                        "order_index": 0,
                                        "exercise_id": squat_id,
                                        "sets": 4,
                                        "reps": 8,
                                        "weight_kg": 100.5,
                                        "notes": "Controlled eccentric",
                                    }
                                ],
                            },
                            {
                                "order_index": 1,
                                "name": "Upper EMOM",
                                "grouping_type": "superset",
                                "timing_protocol": "emom",
                                "timing_config": {"interval_seconds": 60, "total_minutes": 10},
                                "exercises": [
                                    {
                                        "order_index": 0,
                                        "exercise_id": squat_id,
                                        "sets": 3,
                                        "reps": 12,
                                    },
                                    {
                                        "order_index": 1,
                                        "exercise_id": second_ex_id,
                                        "sets": 3,
                                        "reps": 12,
                                        "weight_kg": 20,
                                    },
                                ],
                            },
                            {
                                "order_index": 2,
                                "grouping_type": "circuit",
                                "timing_protocol": "amrap",
                                "timing_config": {"duration_seconds": 720},
                            },
                            {
                                "order_index": 3,
                                "grouping_type": "circuit",
                                "timing_protocol": "tabata",
                                "timing_config": {
                                    "work_seconds": 20,
                                    "rest_seconds": 10,
                                    "rounds": 8,
                                },
                            },
                            {
                                "order_index": 4,
                                "grouping_type": "circuit",
                                "timing_protocol": "for_time",
                                "timing_config": {"time_cap_seconds": 900},
                            },
                        ],
                    },
                )
                assert created.status_code == 201
                routine_data = created.json()["data"]
                routine_id = routine_data["id"]
                assert len(routine_data["blocks"]) == 5
                assert len(routine_data["blocks"][0]["exercises"]) == 1
                first_ex = routine_data["blocks"][0]["exercises"][0]
                assert first_ex["sets"] == 4
                assert first_ex["reps"] == 8
                assert float(first_ex["weight_kg"]) == 100.5
                assert first_ex["exercise"]["id"] == squat_id
                assert len(routine_data["blocks"][1]["exercises"]) == 2
                assert routine_data["blocks"][3]["timing_config"] == {
                    "work_seconds": 20,
                    "rest_seconds": 10,
                    "rounds": 8,
                }

                # 200 list: User A sees 1, User B sees 0
                list_a = await client.get("/api/v1/routines", headers=headers_a)
                list_b = await client.get("/api/v1/routines", headers=headers_b)
                assert list_a.status_code == 200
                assert list_a.json()["meta"]["total"] == 1
                assert list_b.status_code == 200
                assert list_b.json()["meta"]["total"] == 0

                # 403 ownership: User B cannot GET, PATCH, or DELETE User A's routine
                for method, kwargs in (
                    ("GET", {}),
                    ("PATCH", {"json": {"name": "Hijacked"}}),
                    ("DELETE", {}),
                ):
                    resp = await client.request(
                        method,
                        f"/api/v1/routines/{routine_id}",
                        headers=headers_b,
                        **kwargs,
                    )
                    assert resp.status_code == 403
                    assert resp.json()["error"]["code"] == "FORBIDDEN"

                # 200 PATCH own routine (rename + replace blocks with per-set set_details)
                updated = await client.patch(
                    f"/api/v1/routines/{routine_id}",
                    headers=headers_a,
                    json={
                        "name": "Updated Hybrid",
                        "description": "Updated focus",
                        "blocks": [
                            {
                                "order_index": 0,
                                "name": "Pyramid Block",
                                "grouping_type": "superset",
                                "timing_protocol": "tabata",
                                "timing_config": {
                                    "work_seconds": 20,
                                    "rest_seconds": 10,
                                    "rounds": 8,
                                },
                                "exercises": [
                                    {
                                        "exercise_id": squat_id,
                                        "order_index": 0,
                                        "sets": 3,
                                        "set_details": [
                                            {"reps": 12, "weight_kg": 24},
                                            {"reps": 14, "weight_kg": 26},
                                            {"reps": 15, "weight_kg": 28},
                                        ],
                                    }
                                ],
                            }
                        ],
                    },
                )
                assert updated.status_code == 200
                updated_data = updated.json()["data"]
                assert updated_data["name"] == "Updated Hybrid"
                assert updated_data["description"] == "Updated focus"
                assert len(updated_data["blocks"]) == 1
                updated_ex = updated_data["blocks"][0]["exercises"][0]
                assert updated_ex["sets"] == 3
                assert len(updated_ex["set_details"]) == 3
                assert updated_ex["set_details"][0]["reps"] == 12
                assert float(updated_ex["set_details"][0]["weight_kg"]) == 24.0
                assert updated_ex["set_details"][2]["reps"] == 15
                assert float(updated_ex["set_details"][2]["weight_kg"]) == 28.0

                # 200 DELETE (soft delete) -> subsequent GET returns 404
                deleted = await client.delete(
                    f"/api/v1/routines/{routine_id}",
                    headers=headers_a,
                )
                assert deleted.status_code == 200

                after_del = await client.get(
                    f"/api/v1/routines/{routine_id}",
                    headers=headers_a,
                )
                assert after_del.status_code == 404
                assert after_del.json()["error"]["code"] == "ROUTINE_NOT_FOUND"
        finally:
            app.dependency_overrides.pop(get_db, None)
            async with test_session_maker() as cleanup_session:
                await cleanup_session.execute(
                    delete(User).where(User.email.in_([email_a, email_b]))
                )
                await cleanup_session.commit()
            await test_engine.dispose()

    asyncio.run(_scenario())
