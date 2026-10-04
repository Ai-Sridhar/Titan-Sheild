"""
TitanShield Evidence Schemas
"""

from typing import Optional
from pydantic import BaseModel


class EvidenceCreate(BaseModel):
    scan_id: Optional[str] = None
    url: str
    risk_level: Optional[str] = "High"
    risk_score: Optional[int] = 0
    source: Optional[str] = "Manual Scan"
    notes: Optional[str] = None
    screenshot_base64: Optional[str] = None
    file_name: Optional[str] = None


class EvidenceResponse(BaseModel):
    id: str
    scan_id: Optional[str] = None
    url: str
    risk_level: str
    risk_score: int
    source: str
    notes: Optional[str] = None
    file_name: Optional[str] = None
    created_at: str
