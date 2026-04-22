# ⚠️ MOCK — MedTrack detector
# Real implementation: routine learning from 7-day observation data (pending)

import numpy as np
from .base import BaseDetector, DetectionResult
from .mock_detector import MockDetector
from config import DEMO_TRIGGER_INTERVAL_SECONDS


class MedTrackDetector(BaseDetector):
    """
    Detects missed medication based on routine profile + zone activity.
    Status: MOCK — Routine learning begins after 7 days of observation.
    """

    def __init__(self, trigger_interval: int = DEMO_TRIGGER_INTERVAL_SECONDS):
        self._detector = MockDetector("medtrack", severity=2, trigger_interval=trigger_interval)

    def process(self, frame: np.ndarray) -> DetectionResult:
        return self._detector.process(frame)

    def force_trigger(self) -> DetectionResult:
        return self._detector.force_trigger()
