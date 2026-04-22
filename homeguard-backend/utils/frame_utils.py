import cv2
import numpy as np
from typing import List, Tuple, Optional


COLORS = {
    "stove":    (0, 100, 255),    # Orange-red
    "fall":     (0, 0, 255),      # Red
    "child":    (0, 165, 255),    # Orange
    "door":     (255, 165, 0),    # Blue-ish
    "medtrack": (255, 0, 165),    # Purple
    "normal":   (0, 255, 0),      # Green
}


def draw_alert_overlay(
    frame: np.ndarray,
    module: str,
    label: str,
    confidence: float,
    box: Optional[Tuple[int, int, int, int]] = None,
    demo_mode: bool = True,
) -> np.ndarray:
    """
    Draw alert annotation on a video frame.
    Args:
        frame: BGR numpy array
        module: detector module name for color coding
        label: text to display
        confidence: 0.0-1.0
        box: (x1, y1, x2, y2) pixel coordinates, optional
        demo_mode: adds [DEMO] watermark if True
    Returns:
        Annotated frame
    """
    h, w = frame.shape[:2]
    color = COLORS.get(module, COLORS["normal"])
    annotated = frame.copy()

    # Bounding box
    if box:
        x1, y1, x2, y2 = box
        cv2.rectangle(annotated, (x1, y1), (x2, y2), color, 2)
        cv2.putText(
            annotated,
            f"{module.upper()} {confidence:.0%}",
            (x1, y1 - 10),
            cv2.FONT_HERSHEY_SIMPLEX, 0.6, color, 2,
        )

    # Alert banner at top
    banner_h = 40
    cv2.rectangle(annotated, (0, 0), (w, banner_h), color, -1)
    cv2.putText(
        annotated, label[:80], (10, 28),
        cv2.FONT_HERSHEY_SIMPLEX, 0.65, (255, 255, 255), 2,
    )

    # Demo watermark
    if demo_mode:
        cv2.putText(
            annotated, "[DEMO MODE]", (w - 160, h - 15),
            cv2.FONT_HERSHEY_SIMPLEX, 0.55, (0, 200, 255), 1,
        )

    return annotated


def frame_to_jpeg(frame: np.ndarray, quality: int = 80) -> bytes:
    """Encode a BGR frame to JPEG bytes."""
    _, buf = cv2.imencode(".jpg", frame, [cv2.IMWRITE_JPEG_QUALITY, quality])
    return buf.tobytes()


def draw_offline_frame(width: int = 640, height: int = 480) -> np.ndarray:
    """Return a black frame with 'Camera Offline' text."""
    frame = np.zeros((height, width, 3), dtype=np.uint8)
    cv2.putText(
        frame, "CAMERA OFFLINE",
        (width // 2 - 130, height // 2),
        cv2.FONT_HERSHEY_SIMPLEX, 1.2, (60, 60, 60), 2,
    )
    cv2.putText(
        frame, "Check IP Webcam / ngrok connection",
        (width // 2 - 200, height // 2 + 40),
        cv2.FONT_HERSHEY_SIMPLEX, 0.6, (40, 40, 40), 1,
    )
    return frame
