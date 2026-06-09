from fastapi import APIRouter

from app.api.v1.routes.admin import router as admin_router
from app.api.v1.routes.auth import router as auth_router
from app.api.v1.routes.booking import router as booking_router
from app.api.v1.routes.content import router as content_router
from app.api.v1.routes.doctor import router as doctor_router
from app.api.v1.routes.reminders import router as reminders_router


api_router = APIRouter()
api_router.include_router(auth_router, prefix="/auth", tags=["auth"])
api_router.include_router(booking_router, tags=["booking"])
api_router.include_router(content_router, tags=["content"])
api_router.include_router(doctor_router, tags=["doctor"])
api_router.include_router(reminders_router, tags=["reminders"])
api_router.include_router(admin_router, tags=["admin"])
