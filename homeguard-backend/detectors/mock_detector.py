# ⚠️ MOCK DETECTOR
# Returns a triggered alert every N seconds for demo/testing.
# To swap in a real model: replace MockDetector with your real class in each module file.
# The DetectionResult contract must remain identical.

import time
import numpy as np
from .base import BaseDetector, DetectionResult

MOCK_LABELS = {
    "stove": "[MOCK] Stove left unattended — possible fire hazard",
    "fall": "[MOCK] Fall detected — person on floor, no movement",
    "child": "[MOCK] Child entered restricted zone",
    "door": "[MOCK] Unknown person at door",
    "medtrack": "[MOCK] Medication not taken at scheduled time",
}


class MockDetector(BaseDetector):
    """
    Simulates detector output on a fixed timer.
    triggered=True fires every trigger_interval seconds.
    Set trigger_interval=None to disable auto-triggering (always returns normal).
    """

    def __init__(self, module: str, severity: int, trigger_interval: int = 30):
        self.module = module
        self.severity = severity
        self.trigger_interval = trigger_interval
        self._last_trigger: float = 0

    def process(self, frame: np.ndarray) -> DetectionResult:
        now = time.time()
        should_trigger = bool(
            self.trigger_interval
            and (now - self._last_trigger) >= self.trigger_interval
        )
        if should_trigger:
            self._last_trigger = now

        return DetectionResult(
            module=self.module,
            triggered=should_trigger,
            confidence=0.91 if should_trigger else 0.0,
            label=MOCK_LABELS.get(self.module, f"[MOCK] {self.module} alert")
            if should_trigger
            else "Normal — no anomaly detected",
            severity=self.severity if should_trigger else 0,
            snapshot=None,
            meta={"mock": True, "demo_mode": True},
        )

    def force_trigger(self) -> DetectionResult:
        """Manually fire a triggered result (used by /demo/trigger route)."""
        self._last_trigger = 0
        frame = np.zeros((480, 640, 3), dtype=np.uint8)
        return self.process(frame)
