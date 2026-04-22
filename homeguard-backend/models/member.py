from pydantic import BaseModel, EmailStr, Field
from typing import Optional, List
from datetime import datetime
from enum import Enum


class MemberRole(str, Enum):
    elderly = "elderly"
    child = "child"
    adult = "adult"


class FaceEnrollmentStatus(str, Enum):
    pending = "pending"
    enrolled = "enrolled"
    unavailable = "unavailable"


class MemberCreate(BaseModel):
    """
    Register a household member (person living in the home).
    These are the people being monitored — not app login users.
    """
    name: str
    role: MemberRole
    age: int = Field(..., ge=0, le=120)
    phone: str                        # For SMS alert delivery
    email: Optional[EmailStr] = None  # Optional contact email
    photo_url: Optional[str] = None
    notes: Optional[str] = None


class MemberUpdate(BaseModel):
    name: Optional[str] = None
    role: Optional[MemberRole] = None
    age: Optional[int] = None
    phone: Optional[str] = None
    email: Optional[EmailStr] = None
    photo_url: Optional[str] = None
    notes: Optional[str] = None


class MemberOut(BaseModel):
    id: str
    household_id: str
    name: str
    role: MemberRole
    age: int
    phone: str
    email: Optional[str] = None
    photo_url: Optional[str] = None
    notes: Optional[str] = None
    face_enrollment_status: FaceEnrollmentStatus = FaceEnrollmentStatus.pending
    created_at: datetime

    class Config:
        from_attributes = True
