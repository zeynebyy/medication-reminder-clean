"""
Medication repository for database operations.
"""
from typing import List, Optional
from datetime import date
from sqlalchemy.orm import Session, joinedload

from app.models import Medication


class MedicationRepository:
    """Repository for Medication model operations."""
    
    def __init__(self, db: Session):
        self.db = db
    
    def get_by_id(self, medication_id: int, user_id: int) -> Optional[Medication]:
        """Get medication by ID for a specific user."""
        return self.db.query(Medication).filter(
            Medication.id == medication_id,
            Medication.user_id == user_id
        ).first()
    
    def get_all_by_user(self, user_id: int, include_reminders: bool = False) -> List[Medication]:
        """Get all medications for a user."""
        query = self.db.query(Medication).filter(Medication.user_id == user_id)
        
        if include_reminders:
            query = query.options(joinedload(Medication.reminders))
        
        return query.order_by(Medication.created_at.desc()).all()
    
    def get_active_by_user(self, user_id: int, current_date: date) -> List[Medication]:
        """Get active medications for a user (within date range)."""
        return self.db.query(Medication).filter(
            Medication.user_id == user_id,
            Medication.start_date <= current_date,
            (Medication.end_date.is_(None)) | (Medication.end_date >= current_date)
        ).all()
    
    def create(self, user_id: int, **kwargs) -> Medication:
        """Create a new medication."""
        medication = Medication(user_id=user_id, **kwargs)
        self.db.add(medication)
        self.db.commit()
        self.db.refresh(medication)
        return medication
    
    def update(self, medication: Medication, **kwargs) -> Medication:
        """Update medication attributes."""
        for key, value in kwargs.items():
            if hasattr(medication, key) and value is not None:
                setattr(medication, key, value)
        
        self.db.commit()
        self.db.refresh(medication)
        return medication
    
    def delete(self, medication: Medication) -> None:
        """Delete a medication."""
        self.db.delete(medication)
        self.db.commit()
