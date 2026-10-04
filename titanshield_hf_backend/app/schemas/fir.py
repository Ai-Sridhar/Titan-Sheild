"""
TitanShield AI FIR Draft Schemas
"""

from typing import Optional, List
from pydantic import BaseModel


class FIRDraftRequest(BaseModel):
    complaint_id: Optional[str] = None
    custom_notes: Optional[str] = None


class FIRDraftResponse(BaseModel):
    id: str
    complaint_id: str
    draft_title: str
    sections_invoked: List[str]
    fir_content: str
    disclaimer: str = "AI-Assisted Draft — Review Before Submission"
    model_used: str
    created_at: str
    updated_at: str
