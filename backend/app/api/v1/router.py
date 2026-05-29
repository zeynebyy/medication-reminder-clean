"""
API v1 router aggregation.
"""
from fastapi import APIRouter

from app.api.v1.endpoints import auth, medications, reminders, interactions, calendar

router = APIRouter()

# Include all endpoint routers
router.include_router(auth.router)
router.include_router(medications.router)
router.include_router(reminders.router)
router.include_router(interactions.router)
router.include_router(calendar.router)
