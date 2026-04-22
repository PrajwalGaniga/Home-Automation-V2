from fastapi import APIRouter, HTTPException, Depends, Query, WebSocket, WebSocketDisconnect
from bson import ObjectId
from datetime import datetime, timezone
from typing import Optional, List

from database import col_alerts
from models.alert import AlertOut, AcknowledgeRequest
from routes.auth import get_current_user
from services.alert_engine import register_ws, unregister_ws

router = APIRouter(prefix="/alerts", tags=["alerts"])


def _fmt(doc: dict) -> dict:
    doc["id"] = str(doc.pop("_id"))
    doc["household_id"] = str(doc.get("household_id", ""))
    return doc


@router.get("", response_model=List[dict])
async def list_alerts(
    module: Optional[str] = Query(None),
    status: Optional[str] = Query(None),
    limit: int = Query(50, le=200),
    skip: int = Query(0),
    current_user: dict = Depends(get_current_user),
):
    """List alerts for the current household with optional filters."""
    query: dict = {"household_id": current_user["household_id"]}
    if module:
        query["module"] = module
    if status:
        query["status"] = status

    cursor = col_alerts().find(query).sort("triggered_at", -1).skip(skip).limit(limit)
    alerts = []
    async for doc in cursor:
        alerts.append(_fmt(doc))
    return alerts


@router.get("/{alert_id}", response_model=dict)
async def get_alert(alert_id: str, current_user: dict = Depends(get_current_user)):
    try:
        doc = await col_alerts().find_one({
            "_id": ObjectId(alert_id),
            "household_id": current_user["household_id"],
        })
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid alert ID")

    if not doc:
        raise HTTPException(status_code=404, detail="Alert not found")
    return _fmt(doc)


@router.post("/{alert_id}/acknowledge")
async def acknowledge_alert(
    alert_id: str,
    body: AcknowledgeRequest,
    current_user: dict = Depends(get_current_user),
):
    now = datetime.now(timezone.utc)
    result = await col_alerts().update_one(
        {"_id": ObjectId(alert_id), "household_id": current_user["household_id"]},
        {"$set": {
            "status": "acknowledged",
            "acknowledged": True,
            "acknowledged_by": body.acknowledged_by,
            "acknowledged_at": now,
        }},
    )
    if result.matched_count == 0:
        raise HTTPException(status_code=404, detail="Alert not found")
    return {"success": True, "status": "acknowledged"}


@router.post("/{alert_id}/false-positive")
async def mark_false_positive(
    alert_id: str,
    current_user: dict = Depends(get_current_user),
):
    result = await col_alerts().update_one(
        {"_id": ObjectId(alert_id), "household_id": current_user["household_id"]},
        {"$set": {"status": "false_positive", "resolved_at": datetime.now(timezone.utc)}},
    )
    if result.matched_count == 0:
        raise HTTPException(status_code=404, detail="Alert not found")
    return {"success": True, "status": "false_positive"}


@router.delete("/{alert_id}")
async def delete_alert(
    alert_id: str,
    current_user: dict = Depends(get_current_user),
):
    result = await col_alerts().delete_one({
        "_id": ObjectId(alert_id),
        "household_id": current_user["household_id"],
    })
    if result.deleted_count == 0:
        raise HTTPException(status_code=404, detail="Alert not found")
    return {"success": True}


@router.websocket("/live")
async def alerts_live(websocket: WebSocket):
    """
    WebSocket endpoint — pushes real-time alert events to Flutter app.
    Connect at: ws://<host>/alerts/live?token=<jwt>
    Events: { "event": "new_alert", "alert": {...} }
    """
    await websocket.accept()
    register_ws(websocket)
    try:
        while True:
            # Keep connection alive; clients just listen for pushes
            await websocket.receive_text()
    except WebSocketDisconnect:
        pass
    finally:
        unregister_ws(websocket)
