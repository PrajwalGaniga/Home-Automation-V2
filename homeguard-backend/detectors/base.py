from abc import ABC, abstractmethod
from dataclasses import dataclass, field
from typing import Optional
import numpy as np


@dataclass
class DetectionResult:
    """
    Standard result returned by every detector.
    Mock and real detectors both return this same structure.
    Swapping mock → real requires only changing the detector instance.
    """
    module: str               # "stove" | "fall" | "child" | "door" | "medtrack"
    triggered: bool           # True = alert condition met
    confidence: float         # 0.0 to 1.0
    label: str                # Human-readable description
    severity: int             # 1-5 (0 = no alert)
    snapshot: Optional[bytes] = None   # JPEG bytes of triggering frame
    meta: dict = field(default_factory=dict)


class BaseDetector(ABC):
    """
    Abstract base for all detectors.
    Each detector receives a raw video frame and returns a DetectionResult.
    """

    @abstractmethod
    def process(self, frame: np.ndarray) -> DetectionResult:
        """
        Process a single frame.
        Args:
            frame: BGR numpy array from OpenCV
        Returns:
            DetectionResult with triggered=True if alert condition met
        """
        pass
