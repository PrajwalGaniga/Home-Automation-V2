from pydantic import BaseModel, EmailStr, Field
from typing import Optional
from datetime import datetime


class HouseholdCreate(BaseModel):
    name: str
    address: Optional[str] = None
    timezone: str = "Asia/Kolkata"


class HouseholdOut(BaseModel):
    id: str
    name: str
    address: Optional[str] = None
    timezone: str
    created_at: datetime

    class Config:
        from_attributes = True


# ── Users (admins / guardians who log in to the app) ─────────────────────────
class UserRegister(BaseModel):
    """
    Register a new admin account.
    This creates the household AND the admin user in one step.
    Members (elderly, children, etc.) are registered separately via /members.
    """
    # Household info
    household_name: str
    household_address: Optional[str] = None
    timezone: str = "Asia/Kolkata"

    # Admin user info
    name: str
    email: EmailStr
    phone: str
    password: str


class UserLogin(BaseModel):
    email: EmailStr
    password: str


class UserOut(BaseModel):
    id: str
    household_id: str
    name: str
    email: str
    phone: str
    role: str
    created_at: datetime

    class Config:
        from_attributes = True


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserOut


# ── Guardians (contacts who receive alerts — not full app users) ──────────────
class GuardianCreate(BaseModel):
    name: str
    phone: str
    relation: str
    email: Optional[EmailStr] = None


class GuardianOut(GuardianCreate):
    id: str
    household_id: str
