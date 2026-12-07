from __future__ import annotations

from fastapi import status
from sqlalchemy import func
from sqlalchemy.orm import Session

from app.core.exceptions import AppError, ConflictError
from app.core.security import hash_password
from app.models import Student, SuperAdmin, User, UserRole
from app.models.enums import BillStatus
from app.schemas import PlayerSignupRequest, TokenResponse
from app.services.session_service import start_session


def _normalize_mobile(raw: str, label: str = "Mobile") -> str:
    """A phone number must be exactly 10 digits."""
    digits = raw.strip()
    if len(digits) != 10 or not digits.isdigit():
        raise AppError(status.HTTP_400_BAD_REQUEST, f"{label} must be exactly 10 digits")
    return digits


def _optional(value: str | None) -> str | None:
    cleaned = (value or "").strip()
    return cleaned or None


def signup_player(db: Session, payload: PlayerSignupRequest) -> TokenResponse:
    """Creates the player account with email and password, then returns a JWT for it."""
    mobile = _normalize_mobile(payload.mobile, "Player mobile")
    guardian_mobile = _normalize_mobile(payload.guardian_mobile, "Guardian mobile")
    emergency = _optional(payload.emergency_contact)
    if emergency is not None:
        emergency = _normalize_mobile(emergency, "Emergency contact")
    email = payload.email.lower().strip()
    password = payload.password.strip()
    first_name = payload.first_name.strip()
    last_name = payload.last_name.strip()
    guardian_name = payload.guardian_name.strip()

    if len(password) < 6:
        raise AppError(status.HTTP_400_BAD_REQUEST, "Password must be at least 6 characters")
    if not first_name or not guardian_name:
        raise AppError(status.HTTP_400_BAD_REQUEST, "Player name and guardian name are required")
    if db.query(User).filter(func.lower(User.email) == email).first():
        raise ConflictError("An account with this email already exists. Sign in instead.")
    if db.query(Student).filter(Student.mobile == mobile).first():
        raise ConflictError("This mobile is already registered. Sign in instead.")

    admin = db.query(SuperAdmin).order_by(SuperAdmin.admin_id.asc()).first()
    if admin is None:
        raise AppError(status.HTTP_500_INTERNAL_SERVER_ERROR, "Academy is not configured yet")

    user = User(email=email, password_hash=hash_password(password), role=UserRole.PLAYER)
    db.add(user)
    db.flush()

    db.add(
        Student(
            admin_id=admin.admin_id,
            user_id=user.user_id,
            name=f"{first_name} {last_name}".strip(),
            first_name=first_name,
            last_name=last_name or None,
            dob=_optional(payload.dob),
            gender=_optional(payload.gender),
            mobile=mobile,
            emergency_contact=emergency,
            parent_mobile=guardian_mobile,
            guardian_name=guardian_name,
            position=_optional(payload.position),
            preferred_foot=_optional(payload.preferred_foot),
            school=_optional(payload.school),
            school_class=_optional(payload.school_class),
            jersey=_optional(payload.jersey),
            blood_group=_optional(payload.blood_group),
            allergies=_optional(payload.allergies),
            fee_status=BillStatus.DUE,
        )
    )
    db.commit()
    return start_session(db, user)
