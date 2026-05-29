"""
Medication endpoints.
"""
from typing import List
from datetime import date
from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.exceptions import NotFoundException
from app.repositories.medication_repository import MedicationRepository
from app.services.reminder_service import ReminderService
from app.schemas import (
    MedicationCreate, MedicationUpdate, MedicationResponse,
    MedicationWithReminders, ResponseBase
)
from app.api.dependencies import get_current_user
from app.models import User

router = APIRouter(prefix="/medications", tags=["Medications"])


@router.get("", response_model=List[MedicationWithReminders])
def get_medications(
    include_reminders: bool = True,
    active_only: bool = False,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get all medications for current user."""
    medication_repo = MedicationRepository(db)
    
    if active_only:
        medications = medication_repo.get_active_by_user(current_user.id, date.today())
    else:
        medications = medication_repo.get_all_by_user(current_user.id, include_reminders=include_reminders)
    
    return medications


@router.post("", response_model=MedicationResponse, status_code=status.HTTP_201_CREATED)
def create_medication(
    medication_data: MedicationCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Create a new medication."""
    medication_repo = MedicationRepository(db)
    medication = medication_repo.create(
        user_id=current_user.id,
        **medication_data.model_dump()
    )
    return medication


@router.get("/{medication_id}", response_model=MedicationResponse)
def get_medication(
    medication_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Get a specific medication."""
    medication_repo = MedicationRepository(db)
    medication = medication_repo.get_by_id(medication_id, current_user.id)
    
    if not medication:
        raise NotFoundException("Medication not found")
    
    return medication


@router.put("/{medication_id}", response_model=MedicationResponse)
def update_medication(
    medication_id: int,
    medication_data: MedicationUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Update a medication."""
    medication_repo = MedicationRepository(db)
    medication = medication_repo.get_by_id(medication_id, current_user.id)
    
    if not medication:
        raise NotFoundException("Medication not found")
    
    # Update only provided fields
    update_data = medication_data.model_dump(exclude_unset=True)
    medication = medication_repo.update(medication, **update_data)
    
    # Recalculate reminders if frequency changed
    if any(key in update_data for key in ["frequency_type", "frequency_interval", "start_date", "end_date"]):
        reminder_service = ReminderService(db)
        for reminder in medication.reminders:
            reminder_service.update_reminder_trigger(reminder)
    
    return medication


@router.delete("/{medication_id}", response_model=ResponseBase)
def delete_medication(
    medication_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Delete a medication."""
    medication_repo = MedicationRepository(db)
    medication = medication_repo.get_by_id(medication_id, current_user.id)
    
    if not medication:
        raise NotFoundException("Medication not found")
    
    medication_repo.delete(medication)
    return ResponseBase(message="Medication deleted successfully")
