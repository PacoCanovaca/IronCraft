from fastapi import APIRouter

from app.api.v1 import (
    auth,
    client_groups,
    clients,
    dashboard,
    exercises,
    health,
    routines,
    users,
    workout_sessions,
)

api_v1_router = APIRouter()
api_v1_router.include_router(health.router)
api_v1_router.include_router(auth.router)
api_v1_router.include_router(exercises.router)
api_v1_router.include_router(routines.router)
api_v1_router.include_router(workout_sessions.router)
api_v1_router.include_router(dashboard.router)
api_v1_router.include_router(users.router)
api_v1_router.include_router(clients.router)
api_v1_router.include_router(client_groups.router)
