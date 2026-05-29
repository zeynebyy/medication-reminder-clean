"""
Calendar and logs endpoints.
"""
from typing import List, Optional
from datetime import date
from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.repositories.medication_log_repository import MedicationLogRepository
from app.schemas import MedicationLogResponse, DailySummary
from app.api.dependencies import get_current_user
from app.models import User

router = APIRouter(prefix="/calendar", tags=["Calendar & Logs"])


@router.get("/logs", response_model=List[MedicationLogResponse])
def get_medication_logs(
    start_date: Optional[date] = Query(None),
    end_date: Optional[date] = Query(None),
    medication_id: Optional[int] = Query(None),
    limit: int = Query(100, le=500),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get medication logs with optional filters."""
    log_repo = MedicationLogRepository(db)
    logs = log_repo.get_user_logs(
        user_id=current_user.id,
        start_date=start_date,
        end_date=end_date,
        medication_id=medication_id,
        limit=limit
    )
    return logs


@router.get("/summary/{target_date}", response_model=DailySummary)
def get_daily_summary(
    target_date: date,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get summary of medications for a specific day."""
    log_repo = MedicationLogRepository(db)
    summary_data = log_repo.get_daily_summary(current_user.id, target_date)
    
    return DailySummary(
        date=target_date,
        total_medications=summary_data["total"],
        taken=summary_data["taken"],
        skipped=summary_data["skipped"],
        pending=summary_data.get("pending", 0)
    )
