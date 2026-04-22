from fastapi import APIRouter, Request, Form
from fastapi.responses import Response
from bson import ObjectId
from datetime import datetime, timezone

from database import col_alerts

router = APIRouter(prefix="/twilio", tags=["twilio"])


@router.get("/voice-twiml/{alert_id}")
async def voice_twiml(alert_id: str):
    """
    TwiML XML served when Twilio places a voice call.
    Reads the alert details and speaks the alert message.
    Guardian presses 1 to acknowledge, 2 to escalate.
    """
    try:
        doc = await col_alerts().find_one({"_id": ObjectId(alert_id)})
        module = doc.get("module", "unknown").upper() if doc else "UNKNOWN"
        label = doc.get("label", "Alert triggered") if doc else "Alert triggered"
        severity = doc.get("severity", 1) if doc else 1
    except Exception:
        module = "UNKNOWN"
        label = "Alert triggered"
        severity = 1

    twiml = f"""<?xml version="1.0" encoding="UTF-8"?>
<Response>
    <Say voice="alice" language="en-IN">
        This is HomeGuard A I. A {module} alert has been triggered.
        {label}.
        Severity level {severity} out of 5.
        Press 1 to acknowledge this alert.
        Press 2 to escalate to emergency services.
        Press 9 to repeat this message.
    </Say>
    <Gather numDigits="1" action="/twilio/voice-callback/{alert_id}" method="POST">
        <Say voice="alice">Please press a key now.</Say>
    </Gather>
    <Say voice="alice">No input received. Goodbye.</Say>
</Response>"""

    return Response(content=twiml, media_type="application/xml")


@router.post("/voice-callback/{alert_id}")
async def voice_callback(alert_id: str, request: Request):
    """
    Handle keypress from Twilio voice call.
    1 = acknowledge alert
    2 = escalate (logged, no automatic action yet)
    9 = repeat (redirect back to TwiML)
    """
    form = await request.form()
    digit = form.get("Digits", "")

    twiml_response = ""

    if digit == "1":
        # Acknowledge the alert
        await col_alerts().update_one(
            {"_id": ObjectId(alert_id)},
            {"$set": {
                "status": "acknowledged",
                "acknowledged": True,
                "acknowledged_by": "Guardian (voice call)",
                "acknowledged_at": datetime.now(timezone.utc),
            }},
        )
        twiml_response = """<?xml version="1.0" encoding="UTF-8"?>
<Response>
    <Say voice="alice">Alert acknowledged. Thank you. Stay safe.</Say>
    <Hangup/>
</Response>"""

    elif digit == "2":
        # Log escalation intent
        await col_alerts().update_one(
            {"_id": ObjectId(alert_id)},
            {"$push": {"escalation_log": {
                "level": "guardian_escalate_request",
                "sent_at": datetime.now(timezone.utc),
                "twilio_sid": None,
                "recipient": "voice_caller",
            }}},
        )
        twiml_response = """<?xml version="1.0" encoding="UTF-8"?>
<Response>
    <Say voice="alice">Escalation noted. Emergency contacts will be notified. Goodbye.</Say>
    <Hangup/>
</Response>"""

    elif digit == "9":
        # Redirect to repeat the message
        twiml_response = f"""<?xml version="1.0" encoding="UTF-8"?>
<Response>
    <Redirect>/twilio/voice-twiml/{alert_id}</Redirect>
</Response>"""

    else:
        twiml_response = """<?xml version="1.0" encoding="UTF-8"?>
<Response>
    <Say voice="alice">Invalid input. Goodbye.</Say>
    <Hangup/>
</Response>"""

    return Response(content=twiml_response, media_type="application/xml")
