"""
Demo Routes — manual alert triggers for testing and demonstrations.
All routes here bypass the detector pipeline and directly call alert_engine.trigger().
"""

from fastapi import APIRouter, HTTPException, Depends
from typing import Literal
import numpy as np

from routes.auth import get_current_user
from services.alert_engine import trigger as engine_trigger
from detectors.stove import StoveDetector
from detectors.fall import FallDetector
from detectors.child import ChildDetector
from detectors.door import DoorDetector
from detectors.medtrack import MedTrackDetector
from config import DEMO_TRIGGER_INTERVAL_SECONDS

router = APIRouter(prefix="/demo", tags=["demo"])

# Module registry — maps module name to detector instance
_detectors = {
    "stove":    StoveDetector(),
    "fall":     FallDetector(),
    "child":    ChildDetector(),
    "door":     DoorDetector(),
    "medtrack": MedTrackDetector(),
}

_demo_interval = DEMO_TRIGGER_INTERVAL_SECONDS


DEMO_DESCRIPTIONS = {
    "stove":    "Stove left unattended for 15 minutes — possible fire hazard detected",
    "fall":     "Person detected on floor with no movement for 30 seconds",
    "child":    "Child entered restricted kitchen zone without adult supervision",
    "door":     "Unknown person at front door — face not in enrolled list",
    "medtrack": "Evening medication not taken — scheduled time was 8:00 PM",
}


@router.post("/trigger/{module}")
async def trigger_demo(
    module: Literal["stove", "fall", "child", "door", "medtrack"],
    current_user: dict = Depends(get_current_user),
):
    """
    Manually fire a mock alert for any module.
    Used in Demo Mode screen and for demonstrations.
    """
    detector = _detectors.get(module)
    if not detector:
        raise HTTPException(status_code=400, detail=f"Unknown module: {module}")

    # Force a triggered result from the mock
    result = detector.force_trigger()

    await engine_trigger(
        household_id=current_user["household_id"],
        module=result.module,
        severity=result.severity,
        label=result.label,
        meta={**result.meta, "description": DEMO_DESCRIPTIONS.get(module, "")},
    )

    return {
        "success": True,
        "module": module,
        "severity": result.severity,
        "label": result.label,
        "demo": True,
    }


@router.post("/set-timers")
async def set_demo_timers(
    body: dict,
    current_user: dict = Depends(get_current_user),
):
    """
    Set all mock detectors to a shorter trigger interval for demo.
    Body: { "interval_seconds": 10 }
    """
    interval = int(body.get("interval_seconds", 30))
    global _demo_interval
    _demo_interval = interval

    for module, detector in _detectors.items():
        detector._detector.trigger_interval = interval

    return {
        "success": True,
        "demo_mode": True,
        "interval_seconds": interval,
        "active_mocks": list(_detectors.keys()),
    }


@router.post("/reset-timers")
async def reset_demo_timers(current_user: dict = Depends(get_current_user)):
    """Restore production trigger intervals."""
    production_intervals = {
        "stove": 120,
        "fall": 60,
        "child": 90,
        "door": 300,
        "medtrack": 600,
    }
    for module, detector in _detectors.items():
        detector._detector.trigger_interval = production_intervals.get(module, 120)

    return {
        "success": True,
        "demo_mode": False,
        "intervals": production_intervals,
    }


@router.get("/status")
async def demo_status(current_user: dict = Depends(get_current_user)):
    return {
        "demo_mode": True,
        "current_interval_seconds": _demo_interval,
        "active_mocks": [
            {
                "module": module,
                "trigger_interval": det._detector.trigger_interval,
                "last_trigger": det._detector._last_trigger,
            }
            for module, det in _detectors.items()
        ],
    }
