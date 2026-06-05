from fastapi import APIRouter

from app.api.v1 import auth, devices, health, interactions, pairs, users

api_router = APIRouter()
api_router.include_router(health.router, tags=["健康检查"])
api_router.include_router(auth.router, prefix="/auth", tags=["认证"])
api_router.include_router(users.router, prefix="/users", tags=["用户"])
api_router.include_router(pairs.router, prefix="/pairs", tags=["配对"])
api_router.include_router(interactions.router, prefix="/interactions", tags=["互动"])
api_router.include_router(devices.router, prefix="/devices", tags=["设备"])
