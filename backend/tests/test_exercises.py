import asyncio
import uuid
from collections.abc import AsyncGenerator

import httpx
from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.core.config import settings
from app.core.database import get_db
from app.main import app
from app.models.exercise import Exercise
from app.models.user import User
from scripts.seed_exercises import seed_exercises


def test_seed_exercises_is_idempotent_and_get_exercises_endpoint() -> None:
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
        email = f"catalog-{uuid.uuid4().hex[:8]}@example.com"

        try:
            # First and second seed runs must be idempotent
            async with test_session_maker() as session:
                await seed_exercises(session)
            async with test_session_maker() as session:
                created_second, updated_second = await seed_exercises(session)
                assert created_second == 0
                assert updated_second == 20
                count = (
                    await session.execute(select(func.count()).select_from(Exercise))
                ).scalar_one()
                assert count >= 20

            transport = httpx.ASGITransport(app=app)
            async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
                # Unauthenticated -> 401
                unauth = await client.get("/api/v1/exercises")
                assert unauth.status_code == 401
                assert unauth.json()["error"]["code"] == "UNAUTHORIZED"

                # Register standard user
                reg = await client.post(
                    "/api/v1/auth/register",
                    json={"email": email, "password": "strong-password-123"},
                )
                assert reg.status_code == 201
                access_token = reg.json()["data"]["tokens"]["access_token"]
                headers = {"Authorization": f"Bearer {access_token}"}

                # List all exercises -> 200
                all_resp = await client.get("/api/v1/exercises", headers=headers)
                assert all_resp.status_code == 200
                all_body = all_resp.json()
                assert all_body["meta"]["total"] >= 20
                types = {item["exercise_type"] for item in all_body["data"]}
                assert types == {"compound", "isolation"}
                assert all(
                    item["animation_url"].startswith("https://res.cloudinary.com/")
                    and item["animation_url"].endswith(f"/{item['slug']}.gif")
                    for item in all_body["data"]
                )

                # Filtered list -> 200
                filtered = await client.get(
                    "/api/v1/exercises",
                    params={
                        "muscle_group": "quadriceps",
                        "exercise_type": "compound",
                        "equipment": "barbell",
                    },
                    headers=headers,
                )
                assert filtered.status_code == 200
                slugs = [item["slug"] for item in filtered.json()["data"]]
                assert "barbell-back-squat" in slugs

                # Search by name -> 200
                searched = await client.get(
                    "/api/v1/exercises",
                    params={"search": "curl"},
                    headers=headers,
                )
                assert searched.status_code == 200
                assert len(searched.json()["data"]) >= 3

                # Invalid enum filter -> 422
                invalid = await client.get(
                    "/api/v1/exercises",
                    params={"exercise_type": "unknown"},
                    headers=headers,
                )
                assert invalid.status_code == 422
                assert invalid.json()["error"]["code"] == "VALIDATION_ERROR"
        finally:
            app.dependency_overrides.pop(get_db, None)
            async with test_session_maker() as cleanup_session:
                await cleanup_session.execute(delete(User).where(User.email == email))
                await cleanup_session.commit()
            await test_engine.dispose()

    asyncio.run(_scenario())
