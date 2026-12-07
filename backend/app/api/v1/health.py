from fastapi import APIRouter

from app.core.config import settings

router = APIRouter(tags=["health"])


@router.get("/health")
async def health_check() -> dict[str, dict[str, str]]:
    return {
        "data": {
            "status": "ok",
            "environment": settings.app_env,
        },
        "meta": {},
    }
