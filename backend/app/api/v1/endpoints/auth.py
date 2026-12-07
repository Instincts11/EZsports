from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.dependencies import CurrentUser, get_current_user
from app.core.exceptions import AppError
from app.core.security import hash_password, verify_password
from app.schemas import (
    ChangePasswordRequest,
    LoginRequest,
    MeResponse,
    MessageResponse,
    PlayerSignupRequest,
    TokenResponse,
)
from app.services import authenticate, get_me
from app.services.session_service import end_session
from app.services.signup_service import signup_player

router = APIRouter(prefix="/auth", tags=["Auth"])


@router.post(
    "/login",
    response_model=TokenResponse,
    summary="Sign in with email and password",
)
def login(payload: LoginRequest, db: Session = Depends(get_db)) -> TokenResponse:
    """Checks the password and returns a JWT. Send it as `Authorization: Bearer <access_token>`."""
    return authenticate(db, payload)


@router.post(
    "/signup",
    response_model=TokenResponse,
    summary="Create a player account with email and password",
)
def signup(payload: PlayerSignupRequest, db: Session = Depends(get_db)) -> TokenResponse:
    """Creates the player account and returns a login token. Later sign-ins use email and password."""
    return signup_player(db, payload)


@router.get(
    "/me",
    response_model=MeResponse,
    summary="Current user",
)
def me(current: CurrentUser = Depends(get_current_user), db: Session = Depends(get_db)) -> MeResponse:
    """Requires `Authorization: Bearer <access_token>` from POST /api/v1/auth/login."""
    return get_me(db, current.user)


@router.post(
    "/logout",
    response_model=MessageResponse,
    summary="Sign out and set is_logged_in to false",
)
def logout(current: CurrentUser = Depends(get_current_user), db: Session = Depends(get_db)) -> MessageResponse:
    """Coach and player tokens stop working until they sign in again with email and password."""
    end_session(db, current.user)
    return MessageResponse(message="Signed out")


@router.post(
    "/change-password",
    response_model=MessageResponse,
    summary="Change the signed-in user's password",
)
def change_password(
    payload: ChangePasswordRequest,
    current: CurrentUser = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> MessageResponse:
    if not verify_password(payload.current_password, current.user.password_hash):
        raise AppError(400, "Current password is incorrect")
    if len(payload.new_password) < 6:
        raise AppError(400, "New password must be at least 6 characters")
    current.user.password_hash = hash_password(payload.new_password)
    db.commit()
    return MessageResponse(message="Password updated")
