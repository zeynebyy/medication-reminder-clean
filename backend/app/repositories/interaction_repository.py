"""
Interaction warning repository for database operations.
"""
from typing import List, Optional
from datetime import datetime, timedelta
from sqlalchemy.orm import Session
from sqlalchemy import desc

from app.models import InteractionWarning, SeverityLevel


class InteractionRepository:
    """Repository for InteractionWarning model operations."""
    
    def __init__(self, db: Session):
        self.db = db
    
    def get_by_id(self, warning_id: int, user_id: int) -> Optional[InteractionWarning]:
        """Get interaction warning by ID for a specific user."""
        return self.db.query(InteractionWarning).filter(
            InteractionWarning.id == warning_id,
            InteractionWarning.user_id == user_id
        ).first()
    
    def get_user_history(self, user_id: int, limit: int = 50) -> List[InteractionWarning]:
        """Get interaction check history for a user."""
        return self.db.query(InteractionWarning).filter(
            InteractionWarning.user_id == user_id
        ).order_by(desc(InteractionWarning.checked_at)).limit(limit).all()
    
    def get_recent_by_medications(
        self,
        user_id: int,
        med_a: str,
        med_b: str,
        hours: int = 24
    ) -> Optional[InteractionWarning]:
        """Check if a similar interaction was checked recently."""
        cutoff = datetime.utcnow() - timedelta(hours=hours)
        
        # Check both orderings of medication names
        return self.db.query(InteractionWarning).filter(
            InteractionWarning.user_id == user_id,
            InteractionWarning.checked_at >= cutoff,
            (
                ((InteractionWarning.medication_a == med_a) & (InteractionWarning.medication_b == med_b)) |
                ((InteractionWarning.medication_a == med_b) & (InteractionWarning.medication_b == med_a))
            )
        ).first()
    
    def create(
        self,
        user_id: int,
        medication_a: str,
        medication_b: str,
        severity: SeverityLevel,
        message: str,
        source: Optional[str] = None,
        raw_payload: Optional[dict] = None
    ) -> InteractionWarning:
        """Create a new interaction warning."""
        warning = InteractionWarning(
            user_id=user_id,
            medication_a=medication_a,
            medication_b=medication_b,
            severity=severity,
            message=message,
            source=source,
            raw_payload=raw_payload
        )
        self.db.add(warning)
        self.db.commit()
        self.db.refresh(warning)
        return warning
    
    def delete_old_warnings(self, days: int = 90) -> int:
        """Delete interaction warnings older than specified days."""
        cutoff = datetime.utcnow() - timedelta(days=days)
        deleted = self.db.query(InteractionWarning).filter(
            InteractionWarning.checked_at < cutoff
        ).delete()
        self.db.commit()
        return deleted
