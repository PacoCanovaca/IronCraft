from fastapi import APIRouter

from app.api.v1 import auth, exercises, health, routines

api_v1_router = APIRouter()
api_v1_router.include_router(health.router)
api_v1_router.include_router(auth.router)
api_v1_router.include_router(exercises.router)
api_v1_router.include_router(routines.router)
