import os
from dotenv import load_dotenv

load_dotenv()

# ── MongoDB ──────────────────────────────────────────────────────────────────
MONGODB_URI: str = os.getenv("MONGODB_URI", "mongodb://localhost:27017")
DB_NAME: str = "homeguard"

# ── JWT Auth ─────────────────────────────────────────────────────────────────
JWT_SECRET: str = os.getenv("JWT_SECRET", "change_me_in_production")
JWT_ALGORITHM: str = os.getenv("JWT_ALGORITHM", "HS256")
JWT_EXPIRE_MINUTES: int = int(os.getenv("JWT_EXPIRE_MINUTES", "10080"))  # 7 days

# ── Twilio ───────────────────────────────────────────────────────────────────
TWILIO_ACCOUNT_SID: str = os.getenv("TWILIO_ACCOUNT_SID", "")
TWILIO_AUTH_TOKEN: str = os.getenv("TWILIO_AUTH_TOKEN", "")
TWILIO_PHONE_NUMBER: str = os.getenv("TWILIO_PHONE_NUMBER", "")

# ── Stream ───────────────────────────────────────────────────────────────────
# Phone camera → IP Webcam app → ngrok tunnel → this URL
IP_WEBCAM_URL: str = os.getenv("IP_WEBCAM_URL", "http://192.168.1.100:8080/video")

# Ngrok public URL (used for Twilio webhook callbacks)
NGROK_BASE_URL: str = os.getenv("NGROK_BASE_URL", "http://localhost:8000")

# ── Demo / Mock ──────────────────────────────────────────────────────────────
DEMO_MODE: bool = os.getenv("DEMO_MODE", "true").lower() == "true"
DEMO_TRIGGER_INTERVAL_SECONDS: int = int(os.getenv("DEMO_TRIGGER_INTERVAL_SECONDS", "30"))
