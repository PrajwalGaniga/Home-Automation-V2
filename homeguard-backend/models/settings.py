from pydantic import BaseModel
from typing import Optional
from datetime import datetime


class QuietHours(BaseModel):
    enabled: bool = False
    start: str = "22:00"
    end: str = "07:00"


class EscalationSettings(BaseModel):
    sms_delay: int = 60        # seconds after alert before SMS
    voice_delay: int = 120     # seconds after alert before voice call
    emergency_delay: int = 300 # seconds before calling secondary guardian


class ModulesEnabled(BaseModel):
    stove: bool = True
    fall: bool = True
    child: bool = True
    door: bool = True
    medtrack: bool = True


class HouseholdSettings(BaseModel):
    quiet_hours: QuietHours = QuietHours()
    escalation: EscalationSettings = EscalationSettings()
    modules_enabled: ModulesEnabled = ModulesEnabled()
    demo_mode: bool = True
    demo_interval_seconds: int = 30


class HouseholdSettingsOut(HouseholdSettings):
    id: str
    household_id: str

    class Config:
        from_attributes = True
