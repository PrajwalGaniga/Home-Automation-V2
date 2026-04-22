"""
Alert Engine — core alert lifecycle management.

Flow:
  detector fires → trigger() → save to DB → WebSocket broadcast
                             → escalation_loop (background task)
                               → sms_delay → send SMS
                               → voice_delay → voice call
                               → emergency_delay → call secondary guardian
"""

import asyncio
import logging
from datetime import datetime, timezone
from typing import Optional, Set
from bson import ObjectId

from database import col_alerts, col_settings, col_users, col_members
from services.twilio_service import send_sms, make_voice_call

logger = logging.getLogger(__name__)

# ── WebSocket connection registry ─────────────────────────────────────────────
_ws_connections: Set = set()


def register_ws(ws):
    _ws_connections.add(ws)
    logger.debug(f"🔌 WS registered — total: {len(_ws_connections)}")


def unregister_ws(ws):
    _ws_connections.discard(ws)
    logger.debug(f"🔌 WS unregistered — total: {len(_ws_connections)}")


async def _broadcast(payload: dict):
    """Send JSON payload to all connected WebSocket clients."""
    import json
    dead = set()
    for ws in _ws_connections:
        try:
            await ws.send_json(payload)
        except Exception:
            dead.add(ws)
    for ws in dead:
        _ws_connections.discard(ws)


# ── Severity thresholds ───────────────────────────────────────────────────────
SEVERITY_THRESHOLDS = {
    "fall_detected":    5,
    "stove_unattended": 3,
    "child_in_hazard":  4,
    "medication_missed": 2,
    "unknown_at_door":  3,
}


# ── Main trigger function ─────────────────────────────────────────────────────
async def trigger(
    household_id: str,
    module: str,
    severity: int,
    label: str,
    meta: dict,
    snapshot: Optional[bytes] = None,
    zone_id: Optional[str] = None,
    member_id: Optional[str] = None,
):
    """
    Called by detector when an alert condition is met.
    1. Insert alert to MongoDB
    2. Broadcast via WebSocket
    3. Check quiet hours → suppress if needed
    4. Launch escalation loop as background task
    """
    now = datetime.now(timezone.utc)

    alert_doc = {
        "household_id": household_id,
        "module": module,
        "severity": severity,
        "status": "active",
        "triggered_at": now,
        "resolved_at": None,
        "label": label,
        "description": meta.get("description", ""),
        "zone_id": zone_id,
        "member_id": member_id,
        "escalation_log": [],
        "acknowledged": False,
        "acknowledged_by": None,
        "acknowledged_at": None,
        "snapshot_url": None,
        "meta": meta,
    }

    result = await col_alerts().insert_one(alert_doc)
    alert_id = str(result.inserted_id)
    alert_doc["_id"] = str(result.inserted_id)

    logger.info(f"🚨 Alert [{module.upper()}] severity={severity} id={alert_id}")

    # WebSocket broadcast
    await _broadcast({
        "event": "new_alert",
        "alert": {
            "id": alert_id,
            "module": module,
            "severity": severity,
            "label": label,
            "status": "active",
            "triggered_at": now.isoformat(),
            "meta": meta,
        },
    })

    # Load household settings
    settings_doc = await col_settings().find_one({"household_id": household_id})

    # Quiet hours suppression (severity < 4 suppressed during quiet hours)
    if settings_doc and severity < 4:
        qh = settings_doc.get("quiet_hours", {})
        if qh.get("enabled") and _is_quiet_hours(qh.get("start", "22:00"), qh.get("end", "07:00")):
            logger.info(f"🔇 Alert suppressed (quiet hours, severity={severity})")
            return

    # Launch escalation as background task
    asyncio.create_task(
        escalation_loop(alert_id, household_id, severity, module, label, settings_doc)
    )


# ── Escalation state machine ──────────────────────────────────────────────────
async def escalation_loop(
    alert_id: str,
    household_id: str,
    severity: int,
    module: str,
    label: str,
    settings_doc: Optional[dict],
):
    """
    Escalates alert through SMS → voice → secondary guardian.
    Stops if alert is acknowledged at any point.
    """
    escalation = (settings_doc or {}).get("escalation", {})
    sms_delay = escalation.get("sms_delay", 60)
    voice_delay = escalation.get("voice_delay", 120)
    emergency_delay = escalation.get("emergency_delay", 300)

    # Fetch primary guardian phone
    primary = await _get_primary_guardian(household_id)
    secondary = await _get_secondary_guardian(household_id)

    alert_url = f"Alert ID: {alert_id}"
    sms_body = (
        f"🚨 HomeGuard Alert [{module.upper()}]\n"
        f"{label}\n"
        f"Severity: {severity}/5\n"
        f"Please open the HomeGuard app to acknowledge.\n{alert_url}"
    )

    # ── Stage 1: SMS after sms_delay ─────────────────────────────────────────
    await asyncio.sleep(sms_delay)
    if await _is_still_active(alert_id):
        logger.info(f"📱 Escalation Stage 1: SMS for alert {alert_id}")
        if primary:
            sid = await send_sms(primary["phone"], sms_body)
            await _log_escalation(alert_id, "sms", sid, primary.get("name", "primary"))

    # ── Stage 2: Voice call after voice_delay ─────────────────────────────────
    await asyncio.sleep(voice_delay - sms_delay)
    if await _is_still_active(alert_id):
        logger.info(f"📞 Escalation Stage 2: Voice call for alert {alert_id}")
        if primary:
            sid = await make_voice_call(primary["phone"], alert_id)
            await _log_escalation(alert_id, "voice", sid, primary.get("name", "primary"))

    # ── Stage 3: Secondary guardian after emergency_delay ─────────────────────
    await asyncio.sleep(emergency_delay - voice_delay)
    if await _is_still_active(alert_id) and secondary:
        logger.info(f"🆘 Escalation Stage 3: Secondary guardian for alert {alert_id}")
        sid = await send_sms(secondary["phone"], sms_body + "\n[Secondary Guardian Alert]")
        await _log_escalation(alert_id, "emergency", sid, secondary.get("name", "secondary"))
        sid2 = await make_voice_call(secondary["phone"], alert_id)
        await _log_escalation(alert_id, "emergency_voice", sid2, secondary.get("name", "secondary"))


# ── Helper functions ──────────────────────────────────────────────────────────
async def _is_still_active(alert_id: str) -> bool:
    try:
        doc = await col_alerts().find_one({"_id": ObjectId(alert_id)})
        return doc is not None and doc.get("status") == "active"
    except Exception:
        return False


async def _log_escalation(alert_id: str, level: str, twilio_sid: Optional[str], recipient: str):
    entry = {
        "level": level,
        "sent_at": datetime.now(timezone.utc),
        "twilio_sid": twilio_sid,
        "recipient": recipient,
    }
    await col_alerts().update_one(
        {"_id": ObjectId(alert_id)},
        {"$push": {"escalation_log": entry}},
    )


async def _get_primary_guardian(household_id: str) -> Optional[dict]:
    """Return primary guardian (admin user) phone."""
    user = await col_users().find_one({"household_id": household_id, "role": "admin"})
    if user:
        return {"phone": user.get("phone", ""), "name": user.get("name", "Admin")}
    return None


async def _get_secondary_guardian(household_id: str) -> Optional[dict]:
    """Return secondary guardian from guardians list."""
    from database import get_db
    guardian = await get_db()["guardians"].find_one({"household_id": household_id})
    if guardian:
        return {"phone": guardian.get("phone", ""), "name": guardian.get("name", "Guardian")}
    return None


def _is_quiet_hours(start: str, end: str) -> bool:
    """Check if current time falls within quiet hours window."""
    from datetime import datetime
    now = datetime.now()
    current_min = now.hour * 60 + now.minute

    sh, sm = map(int, start.split(":"))
    eh, em = map(int, end.split(":"))
    start_min = sh * 60 + sm
    end_min = eh * 60 + em

    if start_min <= end_min:
        return start_min <= current_min < end_min
    else:  # crosses midnight
        return current_min >= start_min or current_min < end_min
