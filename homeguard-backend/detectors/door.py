# ⚠️ MOCK — DoorSentry detector
# Real implementation: dlib face_recognition + enrolled embeddings (pending enrollment)

import numpy as np
from .base import BaseDetector, DetectionResult
from .mock_detector import MockDetector
from config import DEMO_TRIGGER_INTERVAL_SECONDS


class DoorDetector(BaseDetector):
    """
    Detects unknown person at door (face not in enrolled list).
    Status: MOCK — dlib face embeddings pending enrollment.
    """

    def __init__(self, trigger_interval: int = DEMO_TRIGGER_INTERVAL_SECONDS):
        self._detector = MockDetector("door", severity=3, trigger_interval=trigger_interval)

    def process(self, frame: np.ndarray) -> DetectionResult:
        return self._detector.process(frame)

    def force_trigger(self) -> DetectionResult:
        return self._detector.force_trigger()
