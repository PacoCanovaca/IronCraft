import asyncio
import json
from pathlib import Path

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import AsyncSessionLocal, engine
from app.models.exercise import EquipmentType, Exercise, ExerciseType, MuscleGroup

DATA_FILE = Path(__file__).resolve().parent / "data" / "exercises.json"


async def seed_exercises(session: AsyncSession) -> tuple[int, int]:
    """Idempotently upsert global exercises from JSON. Returns (created, updated)."""
    raw_items: list[dict[str, str]] = json.loads(DATA_FILE.read_text(encoding="utf-8"))
    created = 0
    updated = 0

    for item in raw_items:
        stmt = select(Exercise).where(Exercise.slug == item["slug"])
        existing = (await session.execute(stmt)).scalar_one_or_none()

        muscle_group = MuscleGroup(item["muscle_group"])
        equipment = EquipmentType(item["equipment"])
        exercise_type = ExerciseType(item["exercise_type"])

        if existing is None:
            session.add(
                Exercise(
                    slug=item["slug"],
                    name=item["name"],
                    description=item.get("description"),
                    animation_url=item.get("animation_url"),
                    muscle_group=muscle_group,
                    equipment=equipment,
                    exercise_type=exercise_type,
                )
            )
            created += 1
        else:
            existing.name = item["name"]
            existing.description = item.get("description")
            existing.animation_url = item.get("animation_url")
            existing.muscle_group = muscle_group
            existing.equipment = equipment
            existing.exercise_type = exercise_type
            existing.deleted_at = None
            updated += 1

    await session.commit()
    return created, updated


async def main() -> None:
    try:
        async with AsyncSessionLocal() as session:
            created, updated = await seed_exercises(session)
            print(f"Exercises seeded: {created} created, {updated} updated.")
    finally:
        await engine.dispose()


if __name__ == "__main__":
    asyncio.run(main())
