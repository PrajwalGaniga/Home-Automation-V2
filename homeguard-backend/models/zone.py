from pydantic import BaseModel, Field
from typing import Optional, List, Tuple
from datetime import datetime
from enum import Enum


class ZoneType(str, Enum):
    kitchen = "kitchen"
    bedroom = "bedroom"
    bathroom = "bathroom"
    staircase = "staircase"
    door = "door"
    restricted = "restricted"
    custom = "custom"


class ZoneCreate(BaseModel):
    name: str
    type: ZoneType
    camera_id: str = "default"
    polygon_points: List[List[float]] = []   # [[x,y], ...] normalized 0.0-1.0
    assigned_modules: List[str] = []
    active: bool = True


class ZoneUpdate(BaseModel):
    name: Optional[str] = None
    type: Optional[ZoneType] = None
    polygon_points: Optional[List[List[float]]] = None
    assigned_modules: Optional[List[str]] = None
    active: Optional[bool] = None


class ZoneOut(BaseModel):
    id: str
    household_id: str
    name: str
    type: ZoneType
    camera_id: str
    polygon_points: List[List[float]]
    assigned_modules: List[str]
    active: bool
    created_at: datetime

    class Config:
        from_attributes = True
