"""
User repository for database operations.
"""
from typing import Optional
from sqlalchemy.orm import Session

from app.models import User
from app.core.security import get_password_hash


class UserRepository:
    """Repository for User model operations."""
    
    def __init__(self, db: Session):
        self.db = db
    
    def get_by_id(self, user_id: int) -> Optional[User]:
        """Get user by ID."""
        return self.db.query(User).filter(User.id == user_id).first()
    
    def get_by_email(self, email: str) -> Optional[User]:
        """Get user by email."""
        return self.db.query(User).filter(User.email == email).first()
    
    def create(self, full_name: str, email: str, password: str, timezone: str = "UTC") -> User:
        """Create a new user."""
        hashed_password = get_password_hash(password)
        user = User(
            full_name=full_name,
            email=email,
            hashed_password=hashed_password,
            timezone=timezone,
        )
        self.db.add(user)
        self.db.commit()
        self.db.refresh(user)
        return user
    
    def update(self, user: User, **kwargs) -> User:
        """Update user attributes."""
        for key, value in kwargs.items():
            if hasattr(user, key) and value is not None:
                if key == "password":
                    setattr(user, "hashed_password", get_password_hash(value))
                else:
                    setattr(user, key, value)
        
        self.db.commit()
        self.db.refresh(user)
        return user
    
    def delete(self, user: User) -> None:
        """Delete a user."""
        self.db.delete(user)
        self.db.commit()
