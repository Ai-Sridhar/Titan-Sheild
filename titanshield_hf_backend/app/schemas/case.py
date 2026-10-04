"""
TitanShield Incident Case Schemas
"""

from pydantic import BaseModel


class CaseStatusUpdate(BaseModel):
    status: str


class CaseResponse(BaseModel):
    id: str
    complaint_id: str
    title: str
    category: str
    status: str
    loss_amount: float
    created_at: str
    updated_at: str
