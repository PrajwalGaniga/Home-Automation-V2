from fastapi import APIRouter, HTTPException, Depends
from bson import ObjectId
from datetime import datetime, timezone
from typing import List

from database import col_members
from models.member import MemberCreate, MemberUpdate, MemberOut
from routes.auth import get_current_user

router = APIRouter(prefix="/members", tags=["members"])


def _fmt(doc: dict) -> dict:
    doc["id"] = str(doc.pop("_id"))
    return doc


@router.get("", response_model=List[dict])
async def list_members(current_user: dict = Depends(get_current_user)):
    cursor = col_members().find({"household_id": current_user["household_id"]})
    return [_fmt(doc) async for doc in cursor]


@router.post("", response_model=dict, status_code=201)
async def add_member(body: MemberCreate, current_user: dict = Depends(get_current_user)):
    """
    Add a household member (person being monitored).
    Collect: name, role, age, phone, email for alert delivery.
    """
    doc = body.model_dump()
    doc["household_id"] = current_user["household_id"]
    doc["face_enrollment_status"] = "pending"  # ← PENDING: dlib not ready
    doc["face_embeddings"] = []
    doc["created_at"] = datetime.now(timezone.utc)
    result = await col_members().insert_one(doc)
    doc["id"] = str(result.inserted_id)
    doc.pop("_id", None)
    return doc


@router.get("/{member_id}", response_model=dict)
async def get_member(member_id: str, current_user: dict = Depends(get_current_user)):
    doc = await col_members().find_one({
        "_id": ObjectId(member_id),
        "household_id": current_user["household_id"],
    })
    if not doc:
        raise HTTPException(status_code=404, detail="Member not found")
    return _fmt(doc)


@router.put("/{member_id}", response_model=dict)
async def update_member(
    member_id: str,
    body: MemberUpdate,
    current_user: dict = Depends(get_current_user),
):
    updates = {k: v for k, v in body.model_dump().items() if v is not None}
    if not updates:
        raise HTTPException(status_code=400, detail="No fields to update")

    result = await col_members().update_one(
        {"_id": ObjectId(member_id), "household_id": current_user["household_id"]},
        {"$set": updates},
    )
    if result.matched_count == 0:
        raise HTTPException(status_code=404, detail="Member not found")
    doc = await col_members().find_one({"_id": ObjectId(member_id)})
    return _fmt(doc)


@router.delete("/{member_id}")
async def delete_member(member_id: str, current_user: dict = Depends(get_current_user)):
    result = await col_members().delete_one({
        "_id": ObjectId(member_id),
        "household_id": current_user["household_id"],
    })
    if result.deleted_count == 0:
        raise HTTPException(status_code=404, detail="Member not found")
    return {"success": True}


@router.post("/{member_id}/enroll-face")
async def enroll_face(member_id: str, current_user: dict = Depends(get_current_user)):
    """
    ⚠️ PENDING — Face enrollment not yet functional.
    dlib face_recognition embeddings not trained.
    Returns status badge for UI.
    """
    return {
        "status": "pending",
        "message": "Face recognition model is being trained. Check back soon.",
        "feature": "DoorSentry Face Enrollment",
        "eta": "Coming in next release",
    }


@router.get("/{member_id}/enrollment-status")
async def enrollment_status(member_id: str, current_user: dict = Depends(get_current_user)):
    doc = await col_members().find_one({
        "_id": ObjectId(member_id),
        "household_id": current_user["household_id"],
    })
    if not doc:
        raise HTTPException(status_code=404, detail="Member not found")
    return {
        "member_id": member_id,
        "status": doc.get("face_enrollment_status", "pending"),
        "enrolled_photos": len(doc.get("face_embeddings", [])),
    }
