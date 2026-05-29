"""
Authentication endpoints.
"""
from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.services.auth_service import AuthService
from app.schemas import (
    UserCreate, UserLogin, UserResponse, TokenResponse,
    RefreshTokenRequest, ResponseBase, UserUpdate, PasswordChange
)
from app.api.dependencies import get_current_user
from app.models import User

router = APIRouter(prefix="/auth", tags=["Authentication"])


@router.post("/register", response_model=UserResponse, status_code=status.HTTP_201_CREATED)
def register(
    user_data: UserCreate,
    db: Session = Depends(get_db)
):
    """Register a new user."""
    auth_service = AuthService(db)
    user = auth_service.register(user_data)
    return user


@router.post("/login", response_model=TokenResponse)
def login(
    login_data: UserLogin,
    db: Session = Depends(get_db)
):
    """Authenticate user and return access/refresh tokens."""
    auth_service = AuthService(db)
    tokens = auth_service.login(login_data)
    return tokens


@router.post("/refresh", response_model=TokenResponse)
def refresh_token(
    request: RefreshTokenRequest,
    db: Session = Depends(get_db)
):
    """Refresh access token using refresh token."""
    auth_service = AuthService(db)
    tokens = auth_service.refresh_access_token(request.refresh_token)
    return tokens


@router.get("/me", response_model=UserResponse)
def get_me(
    current_user: User = Depends(get_current_user)
):
    """Get current user information."""
    return current_user


@router.put("/profile", response_model=UserResponse)
def update_profile(
    update_data: UserUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Update current user profile."""
    auth_service = AuthService(db)
    user = auth_service.update_profile(current_user, update_data.model_dump(exclude_unset=True))
    return user


@router.post("/change-password", response_model=ResponseBase)
def change_password(
    data: PasswordChange,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """Change current user password."""
    auth_service = AuthService(db)
    auth_service.change_password(current_user, data.current_password, data.new_password)
    return ResponseBase(message="Password changed successfully")


@router.post("/logout", response_model=ResponseBase)
def logout(
    current_user: User = Depends(get_current_user)
):
    """Logout user (client should discard tokens)."""
    return ResponseBase(message="Logged out successfully")
