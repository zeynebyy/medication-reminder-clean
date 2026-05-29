"""
Reminder repository for database operations.
"""
from typing import List, Optional
from datetime import datetime
from sqlalchemy.orm import Session

from app.models import Reminder


class ReminderRepository:
    """Repository for Reminder model operations."""
    
    def __init__(self, db: Session):
        self.db = db
    
    def get_by_id(self, reminder_id: int) -> Optional[Reminder]:
        """Get reminder by ID."""
        return self.db.query(Reminder).filter(Reminder.id == reminder_id).first()
    
    def get_by_medication(self, medication_id: int) -> List[Reminder]:
        """Get all reminders for a medication."""
        return self.db.query(Reminder).filter(
            Reminder.medication_id == medication_id
        ).order_by(Reminder.reminder_time).all()
    
    def get_pending_reminders(self, cutoff_time: datetime) -> List[Reminder]:
        """Get reminders that need to be triggered."""
        return self.db.query(Reminder).filter(
            Reminder.enabled == True,
            Reminder.next_trigger_at <= cutoff_time
        ).all()
    
    def create(self, medication_id: int, **kwargs) -> Reminder:
        """Create a new reminder."""
        reminder = Reminder(medication_id=medication_id, **kwargs)
        self.db.add(reminder)
        self.db.commit()
        self.db.refresh(reminder)
        return reminder
    
    def update(self, reminder: Reminder, **kwargs) -> Reminder:
        """Update reminder attributes."""
        for key, value in kwargs.items():
            if hasattr(reminder, key) and value is not None:
                setattr(reminder, key, value)
        
        self.db.commit()
        self.db.refresh(reminder)
        return reminder
    
    def delete(self, reminder: Reminder) -> None:
        """Delete a reminder."""
        self.db.delete(reminder)
        self.db.commit()
    
    def bulk_update_next_trigger(self, reminders: List[Reminder]) -> None:
        """Bulk update next_trigger_at for multiple reminders."""
        self.db.bulk_save_objects(reminders)
        self.db.commit()
