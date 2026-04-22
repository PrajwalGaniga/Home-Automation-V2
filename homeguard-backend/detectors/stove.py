# ⚠️ MOCK — StoveWatch detector
# Real implementation: YOLOv8 fire/flame detection model (not trained yet)
# To swap: replace MockDetector with YOLOv8Detector, keep same process() signature

import numpy as np
from .base import BaseDetector, DetectionResult
from .mock_detector import MockDetector
from config import DEMO_TRIGGER_INTERVAL_SECONDS


class StoveDetector(BaseDetector):
    """
    Detects unattended stove / fire / flame.
    Status: MOCK — YOLOv8 fire model pending training.
    """

    def __init__(self, trigger_interval: int = DEMO_TRIGGER_INTERVAL_SECONDS):
        # ← SWAP: replace MockDetector with real YOLOv8FireDetector here
        self._detector = MockDetector("stove", severity=3, trigger_interval=trigger_interval)

    def process(self, frame: np.ndarray) -> DetectionResult:
        return self._detector.process(frame)

    def force_trigger(self) -> DetectionResult:
        return self._detector.force_trigger()
