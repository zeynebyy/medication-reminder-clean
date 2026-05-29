"""
Drug interaction provider interface and implementations.
"""
from abc import ABC, abstractmethod
from typing import List, Dict, Any, Optional
import httpx
from app.models import SeverityLevel
from app.core.config import settings


class InteractionProvider(ABC):
    """Abstract base class for drug interaction providers."""
    
    @abstractmethod
    async def check_interaction(self, medication_a: str, medication_b: str) -> Dict[str, Any]:
        """
        Check for drug interactions between two medications.
        
        Args:
            medication_a: First medication name
            medication_b: Second medication name
            
        Returns:
            Dictionary with interaction details:
            {
                "has_interaction": bool,
                "severity": SeverityLevel,
                "message": str,
                "source": str,
                "raw_data": dict
            }
        """
        pass


class OpenFDAInteractionProvider(InteractionProvider):
    """OpenFDA API implementation for drug interaction checking."""
    
    def __init__(self):
        self.base_url = settings.OPENFDA_API_BASE_URL
        self.api_key = settings.OPENFDA_API_KEY
    
    def _normalize_drug_name(self, name: str) -> str:
        """Normalize drug name for API query."""
        return name.strip().lower()
    
    def _parse_severity(self, raw_data: Dict[str, Any]) -> SeverityLevel:
        """
        Parse severity from OpenFDA response.
        This is a simplified heuristic; real implementation may need more logic.
        """
        # OpenFDA doesn't provide explicit severity, so we infer from available data
        if not raw_data:
            return SeverityLevel.UNKNOWN
        
        # Check for warning indicators in the response
        results = raw_data.get("results", [])
        if not results:
            return SeverityLevel.LOW
        
        # Look for keywords indicating severity
        for result in results:
            warnings = result.get("warnings", [])
            contraindications = result.get("contraindications", [])
            
            if contraindications:
                return SeverityLevel.HIGH
            
            if warnings:
                # Simple keyword-based severity detection
                warning_text = " ".join(warnings).lower()
                if any(word in warning_text for word in ["serious", "severe", "contraindicated", "fatal"]):
                    return SeverityLevel.HIGH
                elif any(word in warning_text for word in ["caution", "monitor", "may"]):
                    return SeverityLevel.MODERATE
                else:
                    return SeverityLevel.LOW
        
        return SeverityLevel.MODERATE
    
    def _build_message(self, medication_a: str, medication_b: str, raw_data: Dict[str, Any]) -> str:
        """Build user-friendly message from API response."""
        if not raw_data or not raw_data.get("results"):
            return f"No known interaction found between {medication_a} and {medication_b}."
        
        results = raw_data.get("results", [])
        messages = []
        
        for result in results:
            warnings = result.get("warnings", [])
            contraindications = result.get("contraindications", [])
            
            if contraindications:
                messages.extend(contraindications)
            elif warnings:
                messages.extend(warnings[:2])  # Limit to first 2 warnings
        
        if messages:
            return " ".join(messages[:3])  # Limit total message length
        
        return f"Potential interaction detected between {medication_a} and {medication_b}. Consult your doctor."
    
    async def check_interaction(self, medication_a: str, medication_b: str) -> Dict[str, Any]:
        """
        Check for drug interactions using OpenFDA API.
        
        Note: OpenFDA's drug interaction data is limited. This implementation
        searches for drug labels and looks for interaction warnings.
        """
        drug_a = self._normalize_drug_name(medication_a)
        drug_b = self._normalize_drug_name(medication_b)
        
        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                # Search for drug label information
                params = {
                    "search": f"(openfda.generic_name:{drug_a} OR openfda.brand_name:{drug_a}) AND (drug_interactions:{drug_b})",
                    "limit": 5
                }
                
                if self.api_key:
                    params["api_key"] = self.api_key
                
                response = await client.get(
                    f"{self.base_url}/label.json",
                    params=params
                )
                
                if response.status_code == 404:
                    # No results found - no known interaction
                    return {
                        "has_interaction": False,
                        "severity": SeverityLevel.LOW,
                        "message": f"No known interaction found between {medication_a} and {medication_b}.",
                        "source": "OpenFDA",
                        "raw_data": {}
                    }
                
                response.raise_for_status()
                data = response.json()
                
                has_interaction = len(data.get("results", [])) > 0
                severity = self._parse_severity(data) if has_interaction else SeverityLevel.LOW
                message = self._build_message(medication_a, medication_b, data)
                
                return {
                    "has_interaction": has_interaction,
                    "severity": severity,
                    "message": message,
                    "source": "OpenFDA",
                    "raw_data": data
                }
                
        except httpx.HTTPError as e:
            # Return unknown status on API error
            return {
                "has_interaction": False,
                "severity": SeverityLevel.UNKNOWN,
                "message": f"Unable to check interaction between {medication_a} and {medication_b}. Please consult your healthcare provider.",
                "source": "OpenFDA",
                "raw_data": {"error": str(e)}
            }


class InteractionProviderFactory:
    """Factory for creating interaction providers."""
    
    @staticmethod
    def get_provider(provider_name: str = "openfda") -> InteractionProvider:
        """
        Get an interaction provider instance.
        
        Args:
            provider_name: Name of the provider ("openfda", "drugbank", etc.)
            
        Returns:
            InteractionProvider instance
        """
        if provider_name.lower() == "openfda":
            return OpenFDAInteractionProvider()
        else:
            raise ValueError(f"Unknown interaction provider: {provider_name}")
