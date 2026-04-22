# ⚠️ MOCK — FallGuard detector
# Real implementation: MediaPipe pose + XGBoost classifier (not trained yet)
# To swap: replace MockDetector with FallXGBoostDetector, keep same process() signature

import numpy as np
from .base import BaseDetector, DetectionResult
from .mock_detector import MockDetector
from config import DEMO_TRIGGER_INTERVAL_SECONDS


class FallDetector(BaseDetector):
    """
    Detects falls / person lying on floor without movement.
    Status: MOCK — MediaPipe + XGBoost model pending.
    """

    def __init__(self, trigger_interval: int = DEMO_TRIGGER_INTERVAL_SECONDS):
        # ← SWAP: replace MockDetector with real FallXGBoostDetector here
        self._detector = MockDetector("fall", severity=5, trigger_interval=trigger_interval)

    def process(self, frame: np.ndarray) -> DetectionResult:
        return self._detector.process(frame)

    def force_trigger(self) -> DetectionResult:
        return self._detector.force_trigger()
