from pydantic import BaseModel, Field
from typing import Optional, List
from datetime import datetime
from enum import Enum


class AlertStatus(str, Enum):
    active = "active"
    acknowledged = "acknowledged"
    resolved = "resolved"
    false_positive = "false_positive"


class AlertModule(str, Enum):
    stove = "stove"
    fall = "fall"
    child = "child"
    door = "door"
    medtrack = "medtrack"


class EscalationEntry(BaseModel):
    level: str          # "sms" | "voice" | "emergency"
    sent_at: datetime
    twilio_sid: Optional[str] = None
    recipient: Optional[str] = None


class AlertBase(BaseModel):
    module: AlertModule
    severity: int = Field(..., ge=1, le=5)
    label: str
    description: Optional[str] = None
    zone_id: Optional[str] = None
    member_id: Optional[str] = None
    snapshot_url: Optional[str] = None
    meta: dict = {}


class AlertCreate(AlertBase):
    household_id: str


class AlertOut(AlertBase):
    id: str
    household_id: str
    status: AlertStatus = AlertStatus.active
    triggered_at: datetime
    resolved_at: Optional[datetime] = None
    escalation_log: List[EscalationEntry] = []
    acknowledged: bool = False
    acknowledged_by: Optional[str] = None
    acknowledged_at: Optional[datetime] = None

    class Config:
        from_attributes = True


class AcknowledgeRequest(BaseModel):
    acknowledged_by: str
