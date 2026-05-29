"""
Database models for the application.
"""
from datetime import datetime
from sqlalchemy import (
    Column, Integer, String, Boolean, DateTime, ForeignKey, Text, Date, JSON, Enum as SQLEnum
)
from sqlalchemy.orm import relationship
import enum

from app.core.database import Base


class User(Base):
    """User model for authentication and profile."""
    
    __tablename__ = "users"
    
    id = Column(Integer, primary_key=True, index=True)
    full_name = Column(String(255), nullable=False)
    email = Column(String(255), unique=True, index=True, nullable=False)
    hashed_password = Column(String(255), nullable=False)
    is_active = Column(Boolean, default=True, nullable=False)
    timezone = Column(String(50), default="UTC", nullable=False)
    birth_date = Column(Date)
    gender = Column(String(20))
    phone_number = Column(String(20))
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    
    # Relationships
    medications = relationship("Medication", back_populates="user", cascade="all, delete-orphan")
    interaction_warnings = relationship("InteractionWarning", back_populates="user", cascade="all, delete-orphan")
    medication_logs = relationship("MedicationLog", back_populates="user", cascade="all, delete-orphan")


class FrequencyType(str, enum.Enum):
    """Frequency type enumeration."""
    DAILY = "daily"
    WEEKLY = "weekly"
    CUSTOM = "custom"
    AS_NEEDED = "as_needed"


class Medication(Base):
    """Medication model."""
    
    __tablename__ = "medications"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    name = Column(String(255), nullable=False)
    dosage = Column(String(100), nullable=False)
    form = Column(String(100))  # tablet, capsule, liquid, injection, etc.
    instructions = Column(Text)
    start_date = Column(Date, nullable=False)
    end_date = Column(Date)
    frequency_type = Column(SQLEnum(FrequencyType), default=FrequencyType.DAILY, nullable=False)
    frequency_interval = Column(Integer, default=1)  # every N days/weeks
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    
    # Relationships
    user = relationship("User", back_populates="medications")
    reminders = relationship("Reminder", back_populates="medication", cascade="all, delete-orphan")
    logs = relationship("MedicationLog", back_populates="medication", cascade="all, delete-orphan")


class Reminder(Base):
    """Reminder model for medication scheduling."""
    
    __tablename__ = "reminders"
    
    id = Column(Integer, primary_key=True, index=True)
    medication_id = Column(Integer, ForeignKey("medications.id", ondelete="CASCADE"), nullable=False, index=True)
    reminder_time = Column(String(5), nullable=False)  # HH:MM format
    days_of_week = Column(JSON)  # [0,1,2,3,4,5,6] for Mon-Sun, null for daily
    enabled = Column(Boolean, default=True, nullable=False)
    last_triggered_at = Column(DateTime)
    next_trigger_at = Column(DateTime, index=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    
    # Relationships
    medication = relationship("Medication", back_populates="reminders")


class SeverityLevel(str, enum.Enum):
    """Severity level for drug interactions."""
    LOW = "low"
    MODERATE = "moderate"
    HIGH = "high"
    UNKNOWN = "unknown"


class InteractionWarning(Base):
    """Drug interaction warning model."""
    
    __tablename__ = "interaction_warnings"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    medication_a = Column(String(255), nullable=False)
    medication_b = Column(String(255), nullable=False)
    severity = Column(SQLEnum(SeverityLevel), default=SeverityLevel.UNKNOWN, nullable=False)
    message = Column(Text, nullable=False)
    source = Column(String(100))  # OpenFDA, DrugBank, etc.
    raw_payload = Column(JSON)  # Store original API response
    checked_at = Column(DateTime, default=datetime.utcnow, nullable=False, index=True)
    
    # Relationships
    user = relationship("User", back_populates="interaction_warnings")


class LogAction(str, enum.Enum):
    """Medication log action types."""
    TAKEN = "taken"
    SKIPPED = "skipped"
    DELAYED = "delayed"


class MedicationLog(Base):
    """Medication log for tracking taken/skipped medications."""
    
    __tablename__ = "medication_logs"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    medication_id = Column(Integer, ForeignKey("medications.id", ondelete="CASCADE"), nullable=False, index=True)
    scheduled_time = Column(DateTime, nullable=False, index=True)
    action = Column(SQLEnum(LogAction), nullable=False)
    action_time = Column(DateTime, default=datetime.utcnow, nullable=False)
    notes = Column(Text)
    
    # Relationships
    user = relationship("User", back_populates="medication_logs")
    medication = relationship("Medication", back_populates="logs")
