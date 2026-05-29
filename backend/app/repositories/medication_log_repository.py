"""
Medication log repository for database operations.
"""
from typing import List, Optional
from datetime import date, datetime
from sqlalchemy.orm import Session
from sqlalchemy import func, desc

from app.models import MedicationLog, LogAction


class MedicationLogRepository:
    """Repository for MedicationLog model operations."""
    
    def __init__(self, db: Session):
        self.db = db
    
    def get_by_id(self, log_id: int, user_id: int) -> Optional[MedicationLog]:
        """Get medication log by ID for a specific user."""
        return self.db.query(MedicationLog).filter(
            MedicationLog.id == log_id,
            MedicationLog.user_id == user_id
        ).first()
    
    def get_user_logs(
        self,
        user_id: int,
        start_date: Optional[date] = None,
        end_date: Optional[date] = None,
        medication_id: Optional[int] = None,
        limit: int = 100
    ) -> List[MedicationLog]:
        """Get medication logs for a user with optional filters."""
        query = self.db.query(MedicationLog).filter(MedicationLog.user_id == user_id)
        
        if start_date:
            query = query.filter(func.date(MedicationLog.scheduled_time) >= start_date)
        
        if end_date:
            query = query.filter(func.date(MedicationLog.scheduled_time) <= end_date)
        
        if medication_id:
            query = query.filter(MedicationLog.medication_id == medication_id)
        
        return query.order_by(desc(MedicationLog.scheduled_time)).limit(limit).all()
    
    def get_daily_summary(self, user_id: int, target_date: date) -> dict:
        """Get summary of medications for a specific day including predicted ones."""
        from app.models import Medication, Reminder, FrequencyType
        
        start = datetime.combine(target_date, datetime.min.time())
        end = datetime.combine(target_date, datetime.max.time())
        now = datetime.now()
        
        # Get actual logs
        logs = self.db.query(MedicationLog).filter(
            MedicationLog.user_id == user_id,
            MedicationLog.scheduled_time >= start,
            MedicationLog.scheduled_time <= end
        ).all()
        
        # Get active medications to predict ones without logs
        active_meds = self.db.query(Medication).filter(
            Medication.user_id == user_id,
            Medication.start_date <= target_date,
            (Medication.end_date.is_(None)) | (Medication.end_date >= target_date)
        ).all()
        
        pending_count = 0
        missed_count = 0
        weekday = target_date.weekday() # 0 is Monday
        
        for med in active_meds:
            # Check frequency interval
            days_since_start = (target_date - med.start_date).days
            if med.frequency_type == FrequencyType.DAILY:
                if days_since_start % med.frequency_interval != 0:
                    continue
            elif med.frequency_type == FrequencyType.WEEKLY:
                if (days_since_start // 7) % med.frequency_interval != 0:
                    continue
            
            # Check reminders for this medication
            for reminder in med.reminders:
                if not reminder.enabled:
                    continue
                
                # Check days of week
                if reminder.days_of_week is not None:
                    if weekday not in reminder.days_of_week:
                        continue
                
                # Check if we have a log for this specific reminder
                has_log = any(
                    l.medication_id == med.id and 
                    l.scheduled_time.strftime('%H:%M') == reminder.reminder_time 
                    for l in logs
                )
                
                if not has_log:
                    # Calculate scheduled datetime
                    scheduled_dt = datetime.combine(
                        target_date, 
                        datetime.strptime(reminder.reminder_time, '%H:%M').time()
                    )
                    
                    if scheduled_dt < now:
                        # Time has passed and no log -> missed (counts as skipped)
                        missed_count += 1
                    else:
                        # Future time -> pending
                        pending_count += 1
        
        actual_skipped = sum(1 for log in logs if log.action == LogAction.SKIPPED)
        
        summary = {
            "taken": sum(1 for log in logs if log.action == LogAction.TAKEN),
            "skipped": actual_skipped + missed_count,
            "delayed": sum(1 for log in logs if log.action == LogAction.DELAYED),
            "total": len(logs) + pending_count + missed_count,
            "pending": pending_count
        }
        
        return summary
    
    def create(
        self,
        user_id: int,
        medication_id: int,
        scheduled_time: datetime,
        action: LogAction,
        notes: Optional[str] = None
    ) -> MedicationLog:
        """Create a new medication log entry."""
        log = MedicationLog(
            user_id=user_id,
            medication_id=medication_id,
            scheduled_time=scheduled_time,
            action=action,
            notes=notes
        )
        self.db.add(log)
        self.db.commit()
        self.db.refresh(log)
        return log
    
    def update(self, log: MedicationLog, **kwargs) -> MedicationLog:
        """Update medication log attributes."""
        for key, value in kwargs.items():
            if hasattr(log, key) and value is not None:
                setattr(log, key, value)
        
        self.db.commit()
        self.db.refresh(log)
        return log
    
    def delete(self, log: MedicationLog) -> None:
        """Delete a medication log."""
        self.db.delete(log)
        self.db.commit()
