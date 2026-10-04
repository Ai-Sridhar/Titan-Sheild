"""
TitanShield Cybercrime Complaint Schemas
"""

from typing import Optional, List
from pydantic import BaseModel, Field


class ComplaintCreate(BaseModel):
    category: str = Field(..., description="Category e.g. 'Phishing', 'Online Fraud', 'UPI/Payment Fraud', 'Identity Theft', 'Account Compromise'")
    complainant_name: str
    complainant_email: str
    complainant_phone: Optional[str] = None
    incident_date: Optional[str] = None
    suspect_url: Optional[str] = None
    description: str
    financial_loss: float = 0.0
    evidence_ids: List[str] = []


class ComplaintUpdate(BaseModel):
    status: Optional[str] = None
    description: Optional[str] = None
    financial_loss: Optional[float] = None


class ComplaintResponse(BaseModel):
    id: str
    category: str
    complainant_name: str
    complainant_email: str
    complainant_phone: Optional[str] = None
    incident_date: Optional[str] = None
    suspect_url: Optional[str] = None
    description: str
    financial_loss: float = 0.0
    evidence_ids: List[str] = []
    status: str
    case_id: Optional[str] = None
    fir_draft_id: Optional[str] = None
    created_at: str
    updated_at: str
