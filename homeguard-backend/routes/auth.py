from fastapi import APIRouter, HTTPException, Depends
from fastapi.security import OAuth2PasswordBearer
from passlib.context import CryptContext
from jose import jwt, JWTError
from datetime import datetime, timezone, timedelta
from bson import ObjectId

from config import JWT_SECRET, JWT_ALGORITHM, JWT_EXPIRE_MINUTES
from database import col_users, col_households, col_settings
from models.household import UserRegister, UserLogin, UserOut, TokenResponse

router = APIRouter(prefix="/auth", tags=["auth"])
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/auth/login")


def _hash(password: str) -> str:
    return pwd_context.hash(password)


def _verify(plain: str, hashed: str) -> bool:
    return pwd_context.verify(plain, hashed)


def _create_token(data: dict) -> str:
    payload = data.copy()
    payload["exp"] = datetime.now(timezone.utc) + timedelta(minutes=JWT_EXPIRE_MINUTES)
    return jwt.encode(payload, JWT_SECRET, algorithm=JWT_ALGORITHM)


async def get_current_user(token: str = Depends(oauth2_scheme)) -> dict:
    try:
        payload = jwt.decode(token, JWT_SECRET, algorithms=[JWT_ALGORITHM])
        user_id = payload.get("sub")
        if not user_id:
            raise HTTPException(status_code=401, detail="Invalid token")
    except JWTError:
        raise HTTPException(status_code=401, detail="Invalid or expired token")

    user = await col_users().find_one({"_id": ObjectId(user_id)})
    if not user:
        raise HTTPException(status_code=401, detail="User not found")
    return user


def _format_user(doc: dict) -> UserOut:
    return UserOut(
        id=str(doc["_id"]),
        household_id=doc["household_id"],
        name=doc["name"],
        email=doc["email"],
        phone=doc.get("phone", ""),
        role=doc["role"],
        created_at=doc["created_at"],
    )


@router.post("/register", response_model=TokenResponse, status_code=201)
async def register(body: UserRegister):
    """
    Register a new household + admin user in one step.
    Returns JWT token immediately — no separate login needed.
    """
    # Check email uniqueness
    existing = await col_users().find_one({"email": body.email})
    if existing:
        raise HTTPException(status_code=400, detail="Email already registered")

    now = datetime.now(timezone.utc)

    # Create household
    household_doc = {
        "name": body.household_name,
        "address": body.household_address,
        "timezone": body.timezone,
        "created_at": now,
    }
    h_result = await col_households().insert_one(household_doc)
    household_id = str(h_result.inserted_id)

    # Create admin user
    user_doc = {
        "household_id": household_id,
        "name": body.name,
        "email": body.email,
        "phone": body.phone,
        "hashed_password": _hash(body.password),
        "role": "admin",
        "created_at": now,
    }
    u_result = await col_users().insert_one(user_doc)
    user_id = str(u_result.inserted_id)

    # Create default household settings
    settings_doc = {
        "household_id": household_id,
        "quiet_hours": {"enabled": False, "start": "22:00", "end": "07:00"},
        "escalation": {"sms_delay": 60, "voice_delay": 120, "emergency_delay": 300},
        "modules_enabled": {"stove": True, "fall": True, "child": True, "door": True, "medtrack": True},
        "demo_mode": True,
        "demo_interval_seconds": 30,
    }
    await col_settings().insert_one(settings_doc)

    token = _create_token({"sub": user_id, "household_id": household_id, "role": "admin"})
    user_doc["_id"] = u_result.inserted_id
    return TokenResponse(access_token=token, user=_format_user(user_doc))


@router.post("/login", response_model=TokenResponse)
async def login(body: UserLogin):
    user = await col_users().find_one({"email": body.email})
    if not user or not _verify(body.password, user["hashed_password"]):
        raise HTTPException(status_code=401, detail="Invalid email or password")

    token = _create_token({
        "sub": str(user["_id"]),
        "household_id": user["household_id"],
        "role": user["role"],
    })
    return TokenResponse(access_token=token, user=_format_user(user))


@router.get("/me", response_model=UserOut)
async def me(current_user: dict = Depends(get_current_user)):
    return _format_user(current_user)
