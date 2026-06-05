from fastapi import APIRouter

from app.schemas.common import ok

router = APIRouter()


@router.get("/health")
async def health_check():
    return ok({"status": "up", "service": "couples-api"})
