"""
Reminder calculation and scheduling service.
"""
from datetime import datetime, timedelta, time as dt_time
from typing import List, Optional
from sqlalchemy.orm import Session

from app.repositories.reminder_repository import ReminderRepository
from app.models import Reminder


class ReminderService:
    """Service for reminder scheduling and calculation."""
    
    def __init__(self, db: Session):
        self.db = db
        self.reminder_repo = ReminderRepository(db)
    
    def calculate_next_trigger(self, reminder: Reminder, base_time: Optional[datetime] = None) -> Optional[datetime]:
        """
        Calculate the next trigger time for a reminder.
        
        Args:
            reminder: Reminder object
            base_time: Base time to calculate from (default: now)
            
        Returns:
            Next trigger datetime or None if reminder is disabled
        """
        if not reminder.enabled:
            return None
        
        base_time = base_time or datetime.utcnow()
        
        # Parse reminder time (HH:MM)
        hour, minute = map(int, reminder.reminder_time.split(":"))
        
        # Start from today at reminder time
        next_trigger = datetime.combine(base_time.date(), dt_time(hour, minute))
        
        # If time already passed today, move to tomorrow
        if next_trigger <= base_time:
            next_trigger += timedelta(days=1)
        
        # Handle days_of_week constraint
        if reminder.days_of_week is not None and len(reminder.days_of_week) > 0:
            # Find next valid day
            max_iterations = 7  # Don't search more than a week
            for _ in range(max_iterations):
                weekday = next_trigger.weekday()  # 0=Monday, 6=Sunday
                if weekday in reminder.days_of_week:
                    break
                next_trigger += timedelta(days=1)
        
        return next_trigger
    
    def update_reminder_trigger(self, reminder: Reminder) -> Reminder:
        """
        Update the next_trigger_at field for a reminder.
        
        Args:
            reminder: Reminder object to update
            
        Returns:
            Updated reminder
        """
        next_trigger = self.calculate_next_trigger(reminder)
        return self.reminder_repo.update(reminder, next_trigger_at=next_trigger)
    
    def process_triggered_reminders(self) -> List[Reminder]:
        """
        Find and process reminders that should be triggered now.
        
        Returns:
            List of triggered reminders
        """
        cutoff = datetime.utcnow()
        pending_reminders = self.reminder_repo.get_pending_reminders(cutoff)
        
        triggered = []
        for reminder in pending_reminders:
            # Mark as triggered
            reminder.last_triggered_at = datetime.utcnow()
            
            # Calculate next trigger
            reminder.next_trigger_at = self.calculate_next_trigger(reminder, base_time=datetime.utcnow())
            
            triggered.append(reminder)
        
        # Bulk update
        if triggered:
            self.reminder_repo.bulk_update_next_trigger(triggered)
        
        return triggered
