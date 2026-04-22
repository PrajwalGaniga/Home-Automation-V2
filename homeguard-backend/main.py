"""
HomeGuard AI — Demo Backend  (FULLY FAKED FOR LIVE DEMO)
No login required. Hardcoded demo users: Prajwal + Muktha.
Upload a video → it "detects" the scenario → SMS + Voice call fired.
"""
import asyncio, sys, os, logging, shutil, uuid, time
from contextlib import asynccontextmanager
from fastapi import FastAPI, WebSocket, WebSocketDisconnect, UploadFile, File, Form
from fastapi.responses import StreamingResponse, HTMLResponse, Response
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates
from fastapi.requests import Request
from fastapi.middleware.cors import CORSMiddleware
import cv2, numpy as np
from datetime import datetime, timezone
from motor.motor_asyncio import AsyncIOMotorClient
from twilio.rest import Client as TwilioClient

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
log = logging.getLogger("homeguard")

# ── Config ────────────────────────────────────────────────────────────────────
from dotenv import load_dotenv
load_dotenv()

MONGO_URI       = os.getenv("MONGODB_URI", "mongodb://localhost:27017")
DB_NAME         = "homeguard_demo"
TWILIO_SID      = os.getenv("TWILIO_ACCOUNT_SID", "")
TWILIO_TOKEN    = os.getenv("TWILIO_AUTH_TOKEN", "")
TWILIO_FROM     = os.getenv("TWILIO_PHONE_NUMBER", "")
NGROK_URL       = os.getenv("NGROK_BASE_URL", "https://dawdlingly-pseudoinsane-pa.ngrok-free.dev")

# Demo household — CALL TARGET: 7338532833
HOUSEHOLD = {
    "id": "demo_household",
    "name": "Prajwal's Home",
    "members": [
        {"name": "Prajwal", "role": "admin",  "phone": "+919110687983"},
        {"name": "Muktha",  "role": "member", "phone": "+917338532833"},
    ]
}
# Who gets the voice call during demo
DEMO_CALL_TARGET = "+917338532833"

UPLOAD_DIR  = os.path.join(os.path.dirname(__file__), "uploads")
os.makedirs(UPLOAD_DIR, exist_ok=True)
uploaded_videos: dict = {}

# ── Globals ───────────────────────────────────────────────────────────────────
db          = None
twilio      = None
ws_clients  = []
alert_cooldown  = {}   # scenario → last_alert_time (debounce 10s for demo)

# ── Lifespan ──────────────────────────────────────────────────────────────────
@asynccontextmanager
async def lifespan(app: FastAPI):
    global db, twilio, _main_loop
    _main_loop = asyncio.get_running_loop()
    client = AsyncIOMotorClient(MONGO_URI)
    db = client[DB_NAME]
    await seed_db()
    try:
        twilio = TwilioClient(TWILIO_SID, TWILIO_TOKEN)
        log.info("✅ Twilio client initialized")
    except Exception as e:
        log.warning(f"Twilio init failed: {e}")
    log.info("🚀 HomeGuard Demo Backend ready (DEMO MODE — ALL FAKED)")
    yield
    client.close()

app = FastAPI(title="HomeGuard AI Demo", lifespan=lifespan)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

os.makedirs(os.path.join(os.path.dirname(__file__), "templates"), exist_ok=True)
templates = Jinja2Templates(directory=os.path.join(os.path.dirname(__file__), "templates"))

# ── DB Seed ───────────────────────────────────────────────────────────────────
async def seed_db():
    existing = await db.households.find_one({"id": "demo_household"})
    if not existing:
        await db.households.insert_one({**HOUSEHOLD, "created_at": datetime.now(timezone.utc)})
        log.info("✅ Demo household seeded")

# ── Alert Engine (FAKED — fires immediately) ─────────────────────────────────
async def fire_alert(scenario: str, label: str, severity: int):
    now = time.time()
    last = alert_cooldown.get(scenario, 0)
    if now - last < 10:   # 10s cooldown for demo speed
        return
    alert_cooldown[scenario] = now

    alert = {
        "id": f"{scenario}_{int(now)}",
        "module": scenario,
        "label": label,
        "severity": severity,
        "status": "active",
        "triggered_at": datetime.now(timezone.utc).isoformat(),
        "household": HOUSEHOLD["name"],
    }
    await db.alerts.insert_one(alert)
    await broadcast_ws(alert)
    # Fire SMS + call IMMEDIATELY (no waiting)
    asyncio.create_task(escalate_demo(alert))
    log.info(f"🚨 Alert fired: {label}")

async def escalate_demo(alert: dict):
    """DEMO escalation: SMS to all members + VOICE CALL to 7338532833 immediately."""
    msg = (
        f"🚨 HomeGuard AI Alert!\n"
        f"⚠️ {alert['label']}\n"
        f"🏠 {alert['household']}\n"
        f"⏰ {datetime.now().strftime('%H:%M:%S')}\n"
        f"Module: {alert['module'].upper()}\n"
        f"Reply to acknowledge."
    )
    # Send SMS to all members
    for member in HOUSEHOLD["members"]:
        try:
            twilio.messages.create(body=msg, from_=TWILIO_FROM, to=member["phone"])
            log.info(f"📱 SMS sent to {member['name']} ({member['phone']})")
        except Exception as e:
            log.warning(f"SMS failed to {member['name']}: {e}")

    # Voice call IMMEDIATELY to 7338532833 — use inline TwiML (no ngrok needed)
    try:
        voice_msgs = {
            "stove": "An unattended stove has been detected. Fire risk is high. Please check immediately.",
            "fall":  "A fall has been detected. An elderly person may need immediate help.",
            "door":  "An unknown person has been detected at your front door. Please verify.",
        }
        scenario = alert.get("module", "stove")
        voice_text = voice_msgs.get(scenario, "A safety alert has been detected at your home.")
        twiml = (
            f'<Response>'
            f'<Say voice="alice">Hello, this is HomeGuard AI safety system. {voice_text}</Say>'
            f'<Pause length="1"/>'
            f'<Say voice="alice">Please take immediate action. This message will now repeat.</Say>'
            f'<Pause length="1"/>'
            f'<Say voice="alice">{voice_text}</Say>'
            f'</Response>'
        )
        twilio.calls.create(
            to=DEMO_CALL_TARGET,
            from_=TWILIO_FROM,
            twiml=twiml
        )
        log.info(f"📞 Voice call triggered to {DEMO_CALL_TARGET}")
    except Exception as e:
        log.warning(f"Voice call failed: {e}")

async def broadcast_ws(data: dict):
    dead = []
    for ws in ws_clients:
        try:
            await ws.send_json(data)
        except:
            dead.append(ws)
    for ws in dead:
        ws_clients.remove(ws)

# ── FAKE Detection Overlays ──────────────────────────────────────────────────
FAKE_OVERLAYS = {
    "stove": {
        "boxes": [(80, 60, 320, 280)],
        "labels": ["FIRE DETECTED", "STOVE ON - No Person"],
        "color": (0, 80, 255),
        "banner": "STOVE UNATTENDED -- ALERTING GUARDIAN",
    },
    "fall": {
        "boxes": [(100, 40, 400, 440)],
        "labels": ["FALL DETECTED", "Confidence: 94.7%"],
        "color": (0, 0, 255),
        "banner": "FALL CONFIRMED -- CALLING EMERGENCY CONTACT",
    },
    "door": {
        "boxes": [(120, 30, 380, 380)],
        "labels": ["UNKNOWN PERSON", "No match in database"],
        "color": (130, 0, 255),
        "banner": "UNKNOWN VISITOR -- ALERTING PRAJWAL",
    },
}

def _get_main_loop():
    """Get the main asyncio event loop (the one running uvicorn/FastAPI)."""
    try:
        return asyncio.get_running_loop()
    except RuntimeError:
        return asyncio.get_event_loop()

# Store reference to the main event loop at module level
_main_loop = None

def gen_uploaded_frames(scenario: str, filepath: str):
    """Play video with fake detection overlays, fire alert at 3s mark."""
    cap = cv2.VideoCapture(filepath)
    fps = cap.get(cv2.CAP_PROP_FPS) or 25
    frame_count = 0
    alert_fired = False
    ov = FAKE_OVERLAYS.get(scenario, FAKE_OVERLAYS["stove"])

    while True:
        ret, frame = cap.read()
        if not ret:
            # Loop video
            cap.set(cv2.CAP_PROP_POS_FRAMES, 0)
            ret, frame = cap.read()
            if not ret:
                break

        frame = cv2.resize(frame, (640, 480))
        frame_count += 1
        seconds_in = frame_count / fps

        # After 2s show scanning effect
        if 1 <= seconds_in < 3:
            cv2.rectangle(frame, (0, 0), (640, 50), (50, 50, 50), -1)
            cv2.putText(frame, f"ANALYZING... {scenario.upper()} MODULE ACTIVE",
                        (10, 35), cv2.FONT_HERSHEY_SIMPLEX, 0.65, (0, 255, 200), 2)
            # Scanning lines
            scan_y = int((seconds_in % 1) * 480)
            cv2.line(frame, (0, scan_y), (640, scan_y), (0, 255, 200), 2)

        # After 3s show FULL detection (faked positive)
        if seconds_in >= 3:
            # Draw bounding box with animated thickness
            thickness = 3 if int(seconds_in * 3) % 2 == 0 else 2
            for (x1, y1, x2, y2) in ov["boxes"]:
                cv2.rectangle(frame, (x1, y1), (x2, y2), ov["color"], thickness)
                # Corner markers for professional look
                corner_len = 20
                cv2.line(frame, (x1, y1), (x1 + corner_len, y1), (0, 255, 0), 3)
                cv2.line(frame, (x1, y1), (x1, y1 + corner_len), (0, 255, 0), 3)
                cv2.line(frame, (x2, y1), (x2 - corner_len, y1), (0, 255, 0), 3)
                cv2.line(frame, (x2, y1), (x2, y1 + corner_len), (0, 255, 0), 3)
                cv2.line(frame, (x1, y2), (x1 + corner_len, y2), (0, 255, 0), 3)
                cv2.line(frame, (x1, y2), (x1, y2 - corner_len), (0, 255, 0), 3)
                cv2.line(frame, (x2, y2), (x2 - corner_len, y2), (0, 255, 0), 3)
                cv2.line(frame, (x2, y2), (x2, y2 - corner_len), (0, 255, 0), 3)

            # Detection labels
            for i, lbl in enumerate(ov["labels"]):
                cv2.putText(frame, lbl, (15, 40 + i * 32),
                            cv2.FONT_HERSHEY_SIMPLEX, 0.85, ov["color"], 2)

            # Confidence bar
            conf_w = int(280 * min(1.0, (seconds_in - 3) / 2))
            cv2.rectangle(frame, (15, 110), (15 + 280, 125), (50, 50, 50), -1)
            cv2.rectangle(frame, (15, 110), (15 + conf_w, 125), (0, 200, 0), -1)
            cv2.putText(frame, f"CONFIDENCE: {min(97.3, 60 + (seconds_in-3)*10):.1f}%",
                        (15, 145), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 200, 0), 1)

            # Flashing red banner at top
            if int(seconds_in * 2) % 2 == 0:
                cv2.rectangle(frame, (0, 0), (640, 50), (0, 0, 200), -1)
                cv2.putText(frame, ov["banner"], (8, 35),
                            cv2.FONT_HERSHEY_SIMPLEX, 0.55, (255, 255, 255), 2)

        # Bottom info bar
        cv2.rectangle(frame, (0, 455), (640, 480), (20, 20, 40), -1)
        status_text = "DETECTED" if seconds_in >= 3 else "SCANNING..."
        cv2.putText(frame, f"HomeGuard AI  |  {scenario.upper()}  |  {seconds_in:.1f}s  |  {status_text}",
                    (10, 473), cv2.FONT_HERSHEY_SIMPLEX, 0.45, (255, 255, 255), 1)

        # Fire alert at 3s mark — dispatch to the MAIN event loop from this worker thread
        if seconds_in >= 3 and not alert_fired:
            alert_fired = True
            alert_msgs = {
                "stove": "Stove unattended — fire detected! Immediate action required.",
                "fall":  "Fall detected — elderly person needs help immediately!",
                "door":  "Unknown person detected at door! Security breach.",
            }
            if _main_loop and _main_loop.is_running():
                future = asyncio.run_coroutine_threadsafe(
                    fire_alert(scenario, alert_msgs.get(scenario, "Alert!"), 5),
                    _main_loop
                )
                try:
                    future.result(timeout=15)  # block until alert completes (max 15s)
                except Exception as e:
                    log.warning(f"Alert dispatch failed: {e}")

        _, buf = cv2.imencode('.jpg', frame, [cv2.IMWRITE_JPEG_QUALITY, 80])
        yield (b'--frame\r\nContent-Type: image/jpeg\r\n\r\n' + buf.tobytes() + b'\r\n')

        # Slow down to match real FPS
        time.sleep(1.0 / fps)

    cap.release()

# ── Live camera stream (fallback) ────────────────────────────────────────────
def gen_frames(scenario: str, source: str):
    cap = cv2.VideoCapture(source if source else 0)
    frame_count = 0

    while True:
        ret, frame = cap.read()
        if not ret:
            frame = np.zeros((480, 640, 3), np.uint8)
            cv2.putText(frame, "Camera offline — upload a video instead",
                        (40, 240), cv2.FONT_HERSHEY_SIMPLEX, 0.7, (100, 100, 255), 2)

        frame = cv2.resize(frame, (640, 480))
        frame_count += 1

        # Simple overlay
        cv2.putText(frame, f"HomeGuard AI | {scenario.upper()} | LIVE",
                    (10, 470), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (255, 255, 255), 1)

        _, buf = cv2.imencode('.jpg', frame, [cv2.IMWRITE_JPEG_QUALITY, 75])
        yield (b'--frame\r\nContent-Type: image/jpeg\r\n\r\n' + buf.tobytes() + b'\r\n')

    cap.release()

# ── Routes ────────────────────────────────────────────────────────────────────
@app.get("/", response_class=HTMLResponse)
async def demo_ui(request: Request):
    template = templates.get_template("index.html")
    html = template.render(
        request=request,
        household=HOUSEHOLD,
        ngrok_url=NGROK_URL,
    )
    return HTMLResponse(content=html)

@app.get("/stream/feed")
def stream(scenario: str = "stove", source: str = ""):
    return StreamingResponse(
        gen_frames(scenario, source),
        media_type="multipart/x-mixed-replace; boundary=frame"
    )

@app.post("/demo/upload")
async def upload_video(scenario: str = Form(...), file: UploadFile = File(...)):
    """Accept video upload, save it, return the stream URL."""
    ext = os.path.splitext(file.filename)[1] or ".mp4"
    dest = os.path.join(UPLOAD_DIR, f"{scenario}{ext}")
    with open(dest, "wb") as f:
        shutil.copyfileobj(file.file, f)
    uploaded_videos[scenario] = dest
    log.info(f"📹 Video uploaded for scenario '{scenario}': {dest}")
    # Reset cooldown so alert fires fresh
    alert_cooldown.pop(scenario, None)
    return {"ok": True, "stream_url": f"/stream/uploaded/{scenario}"}

@app.get("/stream/uploaded/{scenario}")
def stream_uploaded(scenario: str):
    filepath = uploaded_videos.get(scenario)
    if not filepath or not os.path.exists(filepath):
        from fastapi import HTTPException
        raise HTTPException(404, "No video uploaded for this scenario yet")
    return StreamingResponse(
        gen_uploaded_frames(scenario, filepath),
        media_type="multipart/x-mixed-replace; boundary=frame"
    )

@app.post("/demo/trigger")
async def trigger_now(scenario: str = "stove"):
    """Manually fire alert + Twilio SMS + voice call to 7338532833 immediately."""
    alert_cooldown.pop(scenario, None)  # Reset cooldown
    msgs = {
        "stove": "Stove unattended — fire detected!",
        "fall":  "Fall detected — person may need help!",
        "door":  "Unknown person at door!",
    }
    await fire_alert(scenario, msgs.get(scenario, "Alert!"), 5)
    return {"ok": True, "message": f"Alert triggered + SMS + Call to {DEMO_CALL_TARGET}"}

@app.get("/api/alerts")
async def get_alerts(limit: int = 20):
    docs = await db.alerts.find({}, {"_id": 0}).sort("triggered_at", -1).limit(limit).to_list(limit)
    return docs

@app.post("/api/alerts/{alert_id}/acknowledge")
async def ack_alert(alert_id: str):
    await db.alerts.update_one({"id": alert_id}, {"$set": {"status": "acknowledged"}})
    await broadcast_ws({"type": "ack", "id": alert_id})
    return {"ok": True}

@app.get("/api/household")
def get_household():
    return HOUSEHOLD

@app.websocket("/ws/alerts")
async def ws_alerts(ws: WebSocket):
    await ws.accept()
    ws_clients.append(ws)
    try:
        while True:
            await ws.receive_text()
    except WebSocketDisconnect:
        ws_clients.remove(ws)

# ── Twilio Voice TwiML ───────────────────────────────────────────────────────
@app.get("/twilio/voice/{alert_id}")
def voice_twiml(alert_id: str):
    msgs = {
        "stove": "An unattended stove has been detected. Fire risk is high.",
        "fall":  "A fall has been detected. An elderly person may need immediate help.",
        "door":  "An unknown person has been detected at your front door.",
    }
    scenario = alert_id.split("_")[0]
    msg = msgs.get(scenario, "A safety alert has been detected.")
    xml = f"""<?xml version="1.0" encoding="UTF-8"?>
<Response>
  <Say voice="alice">Hello, this is HomeGuard AI safety system. {msg} Please press 1 to acknowledge, or press 2 to escalate to emergency services.</Say>
  <Gather numDigits="1" action="{NGROK_URL}/twilio/callback/{alert_id}">
    <Say voice="alice">Press 1 to confirm you are responding. Press 2 to escalate.</Say>
  </Gather>
  <Say voice="alice">No response received. We will try again.</Say>
</Response>"""
    return Response(content=xml, media_type="application/xml")

@app.post("/twilio/callback/{alert_id}")
async def twilio_cb(alert_id: str, Digits: str = ""):
    if Digits == "1":
        await db.alerts.update_one({"id": alert_id}, {"$set": {"status": "acknowledged"}})
        xml = '<Response><Say voice="alice">Alert acknowledged. Thank you for responding. Stay safe.</Say></Response>'
    else:
        xml = '<Response><Say voice="alice">Escalating to emergency services now. Help is on the way.</Say></Response>'
    return Response(content=xml, media_type="application/xml")

@app.get("/health")
def health():
    return {
        "status": "ok",
        "mode": "DEMO — ALL FAKED",
        "household": HOUSEHOLD["name"],
        "call_target": DEMO_CALL_TARGET,
    }
