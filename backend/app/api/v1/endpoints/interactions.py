"""
Drug interaction endpoints.
"""
from typing import List
from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.services.interaction_service import InteractionService
from app.schemas import InteractionCheckRequest, InteractionWarningResponse
from app.api.dependencies import get_current_user
from app.models import User

router = APIRouter(prefix="/interactions", tags=["Drug Interactions"])


@router.post("/check", response_model=List[InteractionWarningResponse])
async def check_interactions(
    request: InteractionCheckRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """
    Check for drug interactions between multiple medications.
    
    Accepts a list of medication names and checks all pairwise combinations
    for potential interactions using the OpenFDA API.
    """
    interaction_service = InteractionService(db)
    warnings = await interaction_service.check_interactions(current_user.id, request)
    return warnings


@router.get("/history", response_model=List[InteractionWarningResponse])
def get_interaction_history(
    limit: int = 50,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get interaction check history for current user."""
    interaction_service = InteractionService(db)
    history = interaction_service.get_user_history(current_user.id, limit)
    return history
