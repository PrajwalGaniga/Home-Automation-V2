"""
Twilio Service — SMS + Voice call escalation.
Uses real Twilio credentials from .env.
If credentials are missing/invalid, errors are logged but never crash the app.
"""

import logging
from typing import Optional
from config import (
    TWILIO_ACCOUNT_SID,
    TWILIO_AUTH_TOKEN,
    TWILIO_PHONE_NUMBER,
    NGROK_BASE_URL,
)

logger = logging.getLogger(__name__)

try:
    from twilio.rest import Client as TwilioClient
    _twilio = TwilioClient(TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN) if TWILIO_ACCOUNT_SID else None
except Exception as e:
    logger.warning(f"⚠️ Twilio client init failed: {e}")
    _twilio = None


async def send_sms(to_phone: str, message: str) -> Optional[str]:
    """
    Send SMS alert to guardian.
    Returns Twilio message SID or None on failure.
    """
    if not _twilio:
        logger.warning("⚠️ Twilio not configured — SMS skipped")
        return None
    try:
        msg = _twilio.messages.create(
            body=message,
            from_=TWILIO_PHONE_NUMBER,
            to=to_phone,
        )
        logger.info(f"📱 SMS sent to {to_phone}: {msg.sid}")
        return msg.sid
    except Exception as e:
        logger.error(f"❌ SMS failed to {to_phone}: {e}")
        return None


async def make_voice_call(to_phone: str, alert_id: str) -> Optional[str]:
    """
    Place a voice call to guardian.
    TwiML served at /twilio/voice-twiml/{alert_id}
    Returns Twilio call SID or None on failure.
    """
    if not _twilio:
        logger.warning("⚠️ Twilio not configured — voice call skipped")
        return None
    try:
        twiml_url = f"{NGROK_BASE_URL}/twilio/voice-twiml/{alert_id}"
        callback_url = f"{NGROK_BASE_URL}/twilio/voice-callback/{alert_id}"
        call = _twilio.calls.create(
            url=twiml_url,
            from_=TWILIO_PHONE_NUMBER,
            to=to_phone,
            status_callback=callback_url,
            status_callback_method="POST",
        )
        logger.info(f"📞 Voice call to {to_phone}: {call.sid}")
        return call.sid
    except Exception as e:
        logger.error(f"❌ Voice call failed to {to_phone}: {e}")
        return None
