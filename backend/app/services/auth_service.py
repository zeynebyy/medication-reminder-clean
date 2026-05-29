"""
Authentication service.
"""
from typing import Optional
from sqlalchemy.orm import Session

from app.core.security import verify_password, create_access_token, create_refresh_token, decode_token
from app.core.exceptions import UnauthorizedException, ConflictException, ValidationException
from app.repositories.user_repository import UserRepository
from app.models import User
from app.schemas import UserCreate, UserLogin, TokenResponse


class AuthService:
    """Service for authentication operations."""
    
    def __init__(self, db: Session):
        self.db = db
        self.user_repo = UserRepository(db)
    
    def register(self, user_data: UserCreate) -> User:
        """
        Register a new user.
        
        Args:
            user_data: User registration data
            
        Returns:
            Created user object
            
        Raises:
            ConflictException: If email already exists
        """
        # Check if user already exists
        existing_user = self.user_repo.get_by_email(user_data.email)
        if existing_user:
            raise ConflictException("Email already registered")
        
        # Create user
        user = self.user_repo.create(
            full_name=user_data.full_name,
            email=user_data.email,
            password=user_data.password,
            timezone=user_data.timezone
        )
        
        return user
    
    def login(self, login_data: UserLogin) -> TokenResponse:
        """
        Authenticate user and generate tokens.
        
        Args:
            login_data: User login credentials
            
        Returns:
            Access and refresh tokens
            
        Raises:
            UnauthorizedException: If credentials are invalid
        """
        # Get user
        user = self.user_repo.get_by_email(login_data.email)
        if not user:
            raise UnauthorizedException("Invalid credentials")
        
        # Verify password
        if not verify_password(login_data.password, user.hashed_password):
            raise UnauthorizedException("Invalid credentials")
        
        # Check if user is active
        if not user.is_active:
            raise UnauthorizedException("User account is inactive")
        
        # Generate tokens
        access_token = create_access_token({"sub": str(user.id), "email": user.email})
        refresh_token = create_refresh_token({"sub": str(user.id)})
        
        return TokenResponse(
            access_token=access_token,
            refresh_token=refresh_token
        )
    
    def refresh_access_token(self, refresh_token: str) -> TokenResponse:
        """
        Generate new access token from refresh token.
        
        Args:
            refresh_token: Valid refresh token
            
        Returns:
            New access and refresh tokens
            
        Raises:
            UnauthorizedException: If refresh token is invalid
        """
        # Decode refresh token
        payload = decode_token(refresh_token)
        if not payload or payload.get("type") != "refresh":
            raise UnauthorizedException("Invalid refresh token")
        
        # Get user
        user_id = int(payload.get("sub"))
        user = self.user_repo.get_by_id(user_id)
        if not user or not user.is_active:
            raise UnauthorizedException("Invalid refresh token")
        
        # Generate new tokens
        access_token = create_access_token({"sub": str(user.id), "email": user.email})
        new_refresh_token = create_refresh_token({"sub": str(user.id)})
        
        return TokenResponse(
            access_token=access_token,
            refresh_token=new_refresh_token
        )
    
    def get_current_user(self, token: str) -> User:
        """
        Get current user from access token.
        
        Args:
            token: JWT access token
            
        Returns:
            Current user object
            
        Raises:
            UnauthorizedException: If token is invalid
        """
        # Decode token
        payload = decode_token(token)
        if not payload or payload.get("type") != "access":
            raise UnauthorizedException("Invalid access token")
        
        # Get user
        user_id = int(payload.get("sub"))
        user = self.user_repo.get_by_id(user_id)
        if not user or not user.is_active:
            raise UnauthorizedException("Invalid access token")
        
        return user
    def update_profile(self, user: User, update_data: dict) -> User:
        """
        Update user profile information.
        
        Args:
            user: Current user object
            update_data: Dictionary of fields to update
            
        Returns:
            Updated user object
        """
        # Check if email is being changed and if it's already taken
        new_email = update_data.get("email")
        if new_email and new_email != user.email:
            existing_user = self.user_repo.get_by_email(new_email)
            if existing_user:
                raise ConflictException("Email already taken")
        
        return self.user_repo.update(user, **update_data)
    
    def change_password(self, user: User, current_password: str, new_password: str) -> None:
        """
        Change user password.
        
        Args:
            user: Current user object
            current_password: User's current password
            new_password: User's new password
            
        Raises:
            UnauthorizedException: If current password is incorrect
        """
        # Verify current password
        if not verify_password(current_password, user.hashed_password):
            raise UnauthorizedException("Incorrect current password")
        
        self.user_repo.update(user, password=new_password)
