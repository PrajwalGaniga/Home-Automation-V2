# ⚠️ MOCK — ChildSafe detector
# Real implementation: YOLOv8 person detection + zone intersection (pending)

import numpy as np
from .base import BaseDetector, DetectionResult
from .mock_detector import MockDetector
from config import DEMO_TRIGGER_INTERVAL_SECONDS


class ChildDetector(BaseDetector):
    """
    Detects child entering restricted/hazardous zone.
    Status: MOCK — Zone-based person detection pending.
    """

    def __init__(self, trigger_interval: int = DEMO_TRIGGER_INTERVAL_SECONDS):
        self._detector = MockDetector("child", severity=4, trigger_interval=trigger_interval)

    def process(self, frame: np.ndarray) -> DetectionResult:
        return self._detector.process(frame)

    def force_trigger(self) -> DetectionResult:
        return self._detector.force_trigger()
