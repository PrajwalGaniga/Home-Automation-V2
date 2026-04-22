from fastapi import APIRouter, HTTPException, Depends
from bson import ObjectId
from datetime import datetime, timezone
from typing import List

from database import col_zones
from models.zone import ZoneCreate, ZoneUpdate, ZoneOut
from routes.auth import get_current_user

router = APIRouter(prefix="/zones", tags=["zones"])


def _fmt(doc: dict) -> dict:
    doc["id"] = str(doc.pop("_id"))
    return doc


@router.get("", response_model=List[dict])
async def list_zones(current_user: dict = Depends(get_current_user)):
    cursor = col_zones().find({"household_id": current_user["household_id"]})
    return [_fmt(doc) async for doc in cursor]


@router.post("", response_model=dict, status_code=201)
async def create_zone(body: ZoneCreate, current_user: dict = Depends(get_current_user)):
    doc = body.model_dump()
    doc["household_id"] = current_user["household_id"]
    doc["created_at"] = datetime.now(timezone.utc)
    result = await col_zones().insert_one(doc)
    doc["id"] = str(result.inserted_id)
    doc.pop("_id", None)
    return doc


@router.put("/{zone_id}", response_model=dict)
async def update_zone(
    zone_id: str,
    body: ZoneUpdate,
    current_user: dict = Depends(get_current_user),
):
    updates = {k: v for k, v in body.model_dump().items() if v is not None}
    if not updates:
        raise HTTPException(status_code=400, detail="No fields to update")

    result = await col_zones().update_one(
        {"_id": ObjectId(zone_id), "household_id": current_user["household_id"]},
        {"$set": updates},
    )
    if result.matched_count == 0:
        raise HTTPException(status_code=404, detail="Zone not found")
    doc = await col_zones().find_one({"_id": ObjectId(zone_id)})
    return _fmt(doc)


@router.delete("/{zone_id}")
async def delete_zone(zone_id: str, current_user: dict = Depends(get_current_user)):
    result = await col_zones().delete_one({
        "_id": ObjectId(zone_id),
        "household_id": current_user["household_id"],
    })
    if result.deleted_count == 0:
        raise HTTPException(status_code=404, detail="Zone not found")
    return {"success": True}
