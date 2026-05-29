"""
Reminder endpoints.
"""
from typing import List
from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.exceptions import NotFoundException, ForbiddenException
from app.repositories.reminder_repository import ReminderRepository
from app.repositories.medication_repository import MedicationRepository
from app.repositories.medication_log_repository import MedicationLogRepository
from app.services.reminder_service import ReminderService
from app.schemas import (
    ReminderCreate, ReminderUpdate, ReminderResponse,
    MedicationLogCreate, MedicationLogResponse, ResponseBase, LogAction
)
from app.api.dependencies import get_current_user
from app.models import User
from datetime import datetime

router = APIRouter(prefix="/reminders", tags=["Reminders"])


@router.get("", response_model=List[ReminderResponse])
def get_reminders(
    medication_id: int = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get reminders, optionally filtered by medication."""
    reminder_repo = ReminderRepository(db)
    medication_repo = MedicationRepository(db)
    
    if medication_id:
        # Verify medication belongs to user
        medication = medication_repo.get_by_id(medication_id, current_user.id)
        if not medication:
            raise NotFoundException("Medication not found")
        
        reminders = reminder_repo.get_by_medication(medication_id)
    else:
        # Get all reminders for user's medications
        medications = medication_repo.get_all_by_user(current_user.id)
        reminders = []
        for med in medications:
            reminders.extend(reminder_repo.get_by_medication(med.id))
    
    return reminders


@router.post("", response_model=ReminderResponse, status_code=status.HTTP_201_CREATED)
def create_reminder(
    reminder_data: ReminderCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create a new reminder."""
    medication_repo = MedicationRepository(db)
    reminder_repo = ReminderRepository(db)
    reminder_service = ReminderService(db)
    
    # Verify medication belongs to user
    medication = medication_repo.get_by_id(reminder_data.medication_id, current_user.id)
    if not medication:
        raise ForbiddenException("Cannot create reminder for this medication")
    
    # Create reminder
    reminder = reminder_repo.create(**reminder_data.model_dump())
    
    # Calculate next trigger
    reminder = reminder_service.update_reminder_trigger(reminder)
    
    return reminder


@router.put("/{reminder_id}", response_model=ReminderResponse)
def update_reminder(
    reminder_id: int,
    reminder_data: ReminderUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Update a reminder."""
    reminder_repo = ReminderRepository(db)
    medication_repo = MedicationRepository(db)
    reminder_service = ReminderService(db)
    
    reminder = reminder_repo.get_by_id(reminder_id)
    if not reminder:
        raise NotFoundException("Reminder not found")
    
    # Verify medication belongs to user
    medication = medication_repo.get_by_id(reminder.medication_id, current_user.id)
    if not medication:
        raise ForbiddenException("Cannot update this reminder")
    
    # Update reminder
    update_data = reminder_data.model_dump(exclude_unset=True)
    reminder = reminder_repo.update(reminder, **update_data)
    
    # Recalculate next trigger
    reminder = reminder_service.update_reminder_trigger(reminder)
    
    return reminder


@router.delete("/{reminder_id}", response_model=ResponseBase)
def delete_reminder(
    reminder_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Delete a reminder."""
    reminder_repo = ReminderRepository(db)
    medication_repo = MedicationRepository(db)
    
    reminder = reminder_repo.get_by_id(reminder_id)
    if not reminder:
        raise NotFoundException("Reminder not found")
    
    # Verify medication belongs to user
    medication = medication_repo.get_by_id(reminder.medication_id, current_user.id)
    if not medication:
        raise ForbiddenException("Cannot delete this reminder")
    
    reminder_repo.delete(reminder)
    return ResponseBase(message="Reminder deleted successfully")


@router.post("/{reminder_id}/mark-taken", response_model=MedicationLogResponse)
def mark_reminder_taken(
    reminder_id: int,
    scheduled_time: datetime = None,
    notes: str = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Mark a reminder as taken."""
    reminder_repo = ReminderRepository(db)
    medication_repo = MedicationRepository(db)
    log_repo = MedicationLogRepository(db)
    
    reminder = reminder_repo.get_by_id(reminder_id)
    if not reminder:
        raise NotFoundException("Reminder not found")
    
    # Verify medication belongs to user
    medication = medication_repo.get_by_id(reminder.medication_id, current_user.id)
    if not medication:
        raise ForbiddenException("Cannot mark this reminder")
    
    # Create log entry
    log = log_repo.create(
        user_id=current_user.id,
        medication_id=reminder.medication_id,
        scheduled_time=scheduled_time or datetime.utcnow(),
        action=LogAction.TAKEN,
        notes=notes
    )
    
    return log


@router.post("/{reminder_id}/skip", response_model=MedicationLogResponse)
def skip_reminder(
    reminder_id: int,
    scheduled_time: datetime = None,
    notes: str = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Mark a reminder as skipped."""
    reminder_repo = ReminderRepository(db)
    medication_repo = MedicationRepository(db)
    log_repo = MedicationLogRepository(db)
    
    reminder = reminder_repo.get_by_id(reminder_id)
    if not reminder:
        raise NotFoundException("Reminder not found")
    
    # Verify medication belongs to user
    medication = medication_repo.get_by_id(reminder.medication_id, current_user.id)
    if not medication:
        raise ForbiddenException("Cannot skip this reminder")
    
    # Create log entry
    log = log_repo.create(
        user_id=current_user.id,
        medication_id=reminder.medication_id,
        scheduled_time=scheduled_time or datetime.utcnow(),
        action=LogAction.SKIPPED,
        notes=notes
    )
    
    return log
