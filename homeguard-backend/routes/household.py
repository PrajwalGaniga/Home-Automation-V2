from fastapi import APIRouter, HTTPException, Depends
from bson import ObjectId
from datetime import datetime, timezone
from typing import List

from database import col_settings, get_db
from models.household import GuardianCreate, GuardianOut
from models.settings import HouseholdSettings
from routes.auth import get_current_user

router = APIRouter(prefix="/household", tags=["household"])


# ── Settings ──────────────────────────────────────────────────────────────────

@router.get("/settings")
async def get_settings(current_user: dict = Depends(get_current_user)):
    doc = await col_settings().find_one({"household_id": current_user["household_id"]})
    if not doc:
        raise HTTPException(status_code=404, detail="Settings not found")
    doc["id"] = str(doc.pop("_id"))
    return doc


@router.put("/settings")
async def update_settings(
    body: HouseholdSettings,
    current_user: dict = Depends(get_current_user),
):
    updates = body.model_dump()
    result = await col_settings().update_one(
        {"household_id": current_user["household_id"]},
        {"$set": updates},
        upsert=True,
    )
    return {"success": True, "updated": updates}


# ── Guardians ─────────────────────────────────────────────────────────────────

def _guardians_col():
    return get_db()["guardians"]


@router.get("/guardians", response_model=List[dict])
async def list_guardians(current_user: dict = Depends(get_current_user)):
    cursor = _guardians_col().find({"household_id": current_user["household_id"]})
    result = []
    async for doc in cursor:
        doc["id"] = str(doc.pop("_id"))
        result.append(doc)
    return result


@router.post("/guardians", response_model=dict, status_code=201)
async def add_guardian(
    body: GuardianCreate,
    current_user: dict = Depends(get_current_user),
):
    doc = body.model_dump()
    doc["household_id"] = current_user["household_id"]
    doc["created_at"] = datetime.now(timezone.utc)
    result = await _guardians_col().insert_one(doc)
    doc["id"] = str(result.inserted_id)
    doc.pop("_id", None)
    return doc


@router.delete("/guardians/{guardian_id}")
async def delete_guardian(
    guardian_id: str,
    current_user: dict = Depends(get_current_user),
):
    result = await _guardians_col().delete_one({
        "_id": ObjectId(guardian_id),
        "household_id": current_user["household_id"],
    })
    if result.deleted_count == 0:
        raise HTTPException(status_code=404, detail="Guardian not found")
    return {"success": True}
