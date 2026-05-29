"""
Drug interaction service.
"""
from typing import List
from sqlalchemy.orm import Session
from itertools import combinations

from app.repositories.interaction_repository import InteractionRepository
from app.services.interaction_provider import InteractionProviderFactory
from app.models import InteractionWarning
from app.schemas import InteractionCheckRequest


class InteractionService:
    """Service for drug interaction checking."""
    
    def __init__(self, db: Session):
        self.db = db
        self.interaction_repo = InteractionRepository(db)
        self.provider = InteractionProviderFactory.get_provider("openfda")
    
    async def check_interactions(
        self,
        user_id: int,
        request: InteractionCheckRequest
    ) -> List[InteractionWarning]:
        """
        Check for interactions between multiple medications.
        
        Args:
            user_id: User ID for storing results
            request: Request with medication names
            
        Returns:
            List of interaction warnings
        """
        warnings = []
        medication_names = request.medication_names
        
        # Generate all pairwise combinations
        pairs = list(combinations(medication_names, 2))
        
        for med_a, med_b in pairs:
            # Check if we've checked this recently (last 24 hours)
            recent = self.interaction_repo.get_recent_by_medications(user_id, med_a, med_b, hours=24)
            
            if recent:
                # Return cached result
                warnings.append(recent)
            else:
                # Call provider to check interaction
                result = await self.provider.check_interaction(med_a, med_b)
                
                # Only store if there's an interaction or for audit trail
                if result["has_interaction"] or result["severity"].value != "low":
                    warning = self.interaction_repo.create(
                        user_id=user_id,
                        medication_a=med_a,
                        medication_b=med_b,
                        severity=result["severity"],
                        message=result["message"],
                        source=result["source"],
                        raw_payload=result["raw_data"]
                    )
                    warnings.append(warning)
        
        return warnings
    
    def get_user_history(self, user_id: int, limit: int = 50) -> List[InteractionWarning]:
        """Get interaction check history for a user."""
        return self.interaction_repo.get_user_history(user_id, limit)
