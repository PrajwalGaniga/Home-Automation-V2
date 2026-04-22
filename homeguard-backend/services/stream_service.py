"""
StreamService — connects to IP Webcam / ngrok MJPEG stream via OpenCV.

Setup:
1. Install "IP Webcam" app on Android phone
2. Start server in the app → note the local IP (e.g. 192.168.1.100:8080)
3. Expose via ngrok: ngrok http 192.168.1.100:8080
4. Set IP_WEBCAM_URL in .env to the ngrok HTTPS URL + /video
   Example: https://abc123.ngrok.io/video

The frame loop runs in a background thread and populates a shared queue.
"""

import cv2
import threading
import queue
import time
import logging
from typing import Optional

from config import IP_WEBCAM_URL, DEMO_MODE
from utils.frame_utils import draw_offline_frame, frame_to_jpeg

logger = logging.getLogger(__name__)


class StreamService:
    def __init__(self):
        self.source_url: str = IP_WEBCAM_URL
        self._cap: Optional[cv2.VideoCapture] = None
        self._frame_queue: queue.Queue = queue.Queue(maxsize=2)
        self._running = False
        self._thread: Optional[threading.Thread] = None
        self._connected = False
        self._fps = 0.0
        self._lock = threading.Lock()

    def configure(self, url: str):
        """Update source URL and restart capture."""
        logger.info(f"🔧 Stream reconfigured → {url}")
        with self._lock:
            self.source_url = url
        self.stop()
        self.start()

    def start(self):
        """Start the background frame-reading thread."""
        if self._running:
            return
        self._running = True
        self._thread = threading.Thread(target=self._capture_loop, daemon=True)
        self._thread.start()
        logger.info(f"📷 StreamService started → {self.source_url}")

    def stop(self):
        self._running = False
        if self._cap:
            self._cap.release()
        logger.info("⏹ StreamService stopped")

    def get_frame(self) -> Optional[bytes]:
        """
        Get the latest JPEG frame bytes.
        Returns None if camera is offline.
        """
        try:
            return self._frame_queue.get(timeout=0.1)
        except queue.Empty:
            if not self._connected:
                return frame_to_jpeg(draw_offline_frame())
            return None

    def get_latest_raw_frame(self):
        """
        Get raw BGR numpy frame for detector processing.
        Returns None if no frame available.
        """
        return getattr(self, "_latest_raw", None)

    @property
    def status(self) -> dict:
        return {
            "connected": self._connected,
            "fps": round(self._fps, 1),
            "source_url": self.source_url,
        }

    def _capture_loop(self):
        """Background thread: read frames, push to queue."""
        import numpy as np

        reconnect_delay = 3
        while self._running:
            logger.info(f"🔗 Connecting to stream: {self.source_url}")
            self._cap = cv2.VideoCapture(self.source_url)

            if not self._cap.isOpened():
                logger.warning(f"❌ Cannot connect to {self.source_url}. Retrying in {reconnect_delay}s…")
                self._connected = False
                self._fps = 0.0
                time.sleep(reconnect_delay)
                continue

            self._connected = True
            logger.info("✅ Stream connected")

            frame_count = 0
            t_start = time.time()

            while self._running:
                ret, frame = self._cap.read()
                if not ret:
                    logger.warning("⚠️ Frame read failed — reconnecting…")
                    self._connected = False
                    break

                # Store raw frame for detectors
                self._latest_raw = frame

                # Encode to JPEG and push to queue
                jpeg = frame_to_jpeg(frame)
                try:
                    self._frame_queue.put_nowait(jpeg)
                except queue.Full:
                    try:
                        self._frame_queue.get_nowait()
                        self._frame_queue.put_nowait(jpeg)
                    except queue.Empty:
                        pass

                # FPS calculation
                frame_count += 1
                elapsed = time.time() - t_start
                if elapsed > 1.0:
                    self._fps = frame_count / elapsed
                    frame_count = 0
                    t_start = time.time()

            self._cap.release()
            if self._running:
                time.sleep(reconnect_delay)


# Singleton instance shared across the app
stream_service = StreamService()
