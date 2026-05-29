"""
Pydantic schemas for request/response validation.
"""
from datetime import datetime, date, time
from typing import Optional, List
from pydantic import BaseModel, EmailStr, Field, field_validator, ValidationInfo
from enum import Enum


# ========== Enums ==========
class FrequencyType(str, Enum):
    DAILY = "daily"
    WEEKLY = "weekly"
    CUSTOM = "custom"
    AS_NEEDED = "as_needed"


class SeverityLevel(str, Enum):
    LOW = "low"
    MODERATE = "moderate"
    HIGH = "high"
    UNKNOWN = "unknown"


class LogAction(str, Enum):
    TAKEN = "taken"
    SKIPPED = "skipped"
    DELAYED = "delayed"


# ========== Base Response ==========
class ResponseBase(BaseModel):
    """Base response model."""
    success: bool = True
    message: str = "Success"


# ========== User Schemas ==========
class UserBase(BaseModel):
    full_name: str = Field(..., min_length=1, max_length=255)
    email: EmailStr
    timezone: str = "UTC"
    birth_date: Optional[date] = None
    gender: Optional[str] = Field(None, max_length=20)
    phone_number: Optional[str] = Field(None, max_length=20)


class UserCreate(UserBase):
    password: str = Field(..., min_length=8, max_length=100)
    
    @field_validator("password")
    @classmethod
    def validate_password(cls, v):
        if not any(char.isdigit() for char in v):
            raise ValueError("Password must contain at least one digit")
        if not any(char.isalpha() for char in v):
            raise ValueError("Password must contain at least one letter")
        return v


class UserLogin(BaseModel):
    email: EmailStr
    password: str


class UserResponse(UserBase):
    id: int
    is_active: bool
    created_at: datetime
    
    model_config = {
        "from_attributes": True
    }


class UserUpdate(BaseModel):
    full_name: Optional[str] = Field(None, min_length=1, max_length=255)
    email: Optional[EmailStr] = None
    timezone: Optional[str] = "UTC"
    birth_date: Optional[date] = None
    gender: Optional[str] = Field(None, max_length=20)
    phone_number: Optional[str] = Field(None, max_length=20)


class PasswordChange(BaseModel):
    current_password: str
    new_password: str = Field(..., min_length=8, max_length=100)


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"


class RefreshTokenRequest(BaseModel):
    refresh_token: str


# ========== Medication Schemas ==========
class MedicationBase(BaseModel):
    name: str = Field(..., min_length=1, max_length=255)
    dosage: str = Field(..., max_length=100)
    form: Optional[str] = Field(None, max_length=100)
    instructions: Optional[str] = None
    start_date: date
    end_date: Optional[date] = None
    frequency_type: FrequencyType = FrequencyType.DAILY
    frequency_interval: int = Field(1, ge=1)
    
    @field_validator("end_date")
    @classmethod
    def validate_end_date(cls, v, info: ValidationInfo):
        if v and info.data.get("start_date") and v < info.data.get("start_date"):
            raise ValueError("end_date must be after start_date")
        return v


class MedicationCreate(MedicationBase):
    pass


class MedicationUpdate(BaseModel):
    name: Optional[str] = Field(None, min_length=1, max_length=255)
    dosage: Optional[str] = Field(None, max_length=100)
    form: Optional[str] = Field(None, max_length=100)
    instructions: Optional[str] = None
    start_date: Optional[date] = None
    end_date: Optional[date] = None
    frequency_type: Optional[FrequencyType] = None
    frequency_interval: Optional[int] = Field(None, ge=1)


class MedicationResponse(MedicationBase):
    id: int
    user_id: int
    created_at: datetime
    updated_at: datetime
    
    model_config = {
        "from_attributes": True
    }


# ========== Reminder Schemas ==========
class ReminderBase(BaseModel):
    reminder_time: str = Field(..., pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")
    days_of_week: Optional[List[int]] = Field(None, min_items=1, max_items=7)
    enabled: bool = True
    
    @field_validator("days_of_week")
    @classmethod
    def validate_days(cls, v):
        if v is not None:
            for day in v:
                if day < 0 or day > 6:
                    raise ValueError("days_of_week must be between 0 (Mon) and 6 (Sun)")
        return v


class ReminderCreate(ReminderBase):
    medication_id: int


class ReminderUpdate(BaseModel):
    reminder_time: Optional[str] = Field(None, pattern=r"^([0-1][0-9]|2[0-3]):[0-5][0-9]$")
    days_of_week: Optional[List[int]] = Field(None, min_items=1, max_items=7)
    enabled: Optional[bool] = None


class ReminderResponse(ReminderBase):
    id: int
    medication_id: int
    last_triggered_at: Optional[datetime]
    next_trigger_at: Optional[datetime]
    created_at: datetime
    updated_at: datetime
    
    model_config = {
        "from_attributes": True
    }


# ========== Interaction Schemas ==========
class InteractionCheckRequest(BaseModel):
    medication_names: List[str] = Field(..., min_items=2)


class InteractionWarningResponse(BaseModel):
    id: int
    medication_a: str
    medication_b: str
    severity: SeverityLevel
    message: str
    source: Optional[str]
    checked_at: datetime
    
    model_config = {
        "from_attributes": True
    }


# ========== Medication Log Schemas ==========
class MedicationLogCreate(BaseModel):
    medication_id: int
    scheduled_time: datetime
    action: LogAction
    notes: Optional[str] = None


class MedicationLogResponse(BaseModel):
    id: int
    medication_id: int
    scheduled_time: datetime
    action: LogAction
    action_time: datetime
    notes: Optional[str]
    
    model_config = {
        "from_attributes": True
    }


# ========== Calendar/Summary Schemas ==========
class DailySummary(BaseModel):
    date: date
    total_medications: int
    taken: int
    skipped: int
    pending: int


class MedicationWithReminders(MedicationResponse):
    reminders: List[ReminderResponse]
