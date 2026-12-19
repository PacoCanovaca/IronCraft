from sqlalchemy.ext.asyncio import AsyncSession

from app.models.user import User
from app.repositories.dashboard_repository import DashboardRepository
from app.schemas.dashboard import DashboardSummaryResponse
from app.schemas.routine import RoutineResponse


class DashboardService:
    def __init__(self, db: AsyncSession) -> None:
        self.db = db
        self.dashboard = DashboardRepository(db)

    async def get_summary(self, current_user: User) -> DashboardSummaryResponse:
        top_exercises = await self.dashboard.get_top_exercises(current_user.id, limit=5)
        recent_routines = await self.dashboard.get_recent_routines(current_user.id, limit=4)
        return DashboardSummaryResponse(
            top_exercises=top_exercises,
            recent_routines=[RoutineResponse.model_validate(r) for r in recent_routines],
        )
