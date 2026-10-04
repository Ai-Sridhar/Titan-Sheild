"""
TitanShield Cybercrime Complaint & FIR Draft Endpoints
Manages structured complaints and statutory FIR draft generation with strict UID isolation.
"""

from typing import List, Optional, Dict, Any
from fastapi import APIRouter, HTTPException, Depends, status
from app.schemas.complaint import ComplaintCreate, ComplaintUpdate, ComplaintResponse
from app.schemas.fir import FIRDraftRequest, FIRDraftResponse
from app.services.complaint_service import ComplaintService
from app.services.fir_service import FIRService
from app.core.security import get_current_user_claims

router = APIRouter()


@router.post("/complaints", response_model=ComplaintResponse, summary="Register a cybercrime complaint")
def create_complaint(payload: ComplaintCreate, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Creates a new cybercrime incident complaint and automatically registers a tracking case.
    Strictly associated with authenticated Firebase UID.
    """
    try:
        return ComplaintService.create_complaint(payload, user_id=user["uid"])
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Failed to register complaint: {str(e)}"
        )


@router.get("/complaints", response_model=List[ComplaintResponse], summary="List all complaints")
def get_complaints(user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Lists all complaints registered by the authenticated user.
    """
    return ComplaintService.get_all(user_id=user["uid"])


@router.get("/complaints/{complaint_id}", response_model=ComplaintResponse, summary="Get complaint details")
def get_complaint(complaint_id: str, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Retrieves complaint details. Enforces UID isolation.
    """
    c = ComplaintService.get_by_id(user_id=user["uid"], c_id=complaint_id)
    if not c:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Complaint not found or access unauthorized."
        )
    return c


@router.put("/complaints/{complaint_id}", response_model=ComplaintResponse, summary="Update complaint details")
def update_complaint(complaint_id: str, payload: ComplaintUpdate, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Updates status, notes, or loss details for a complaint owned by the authenticated user.
    """
    c = ComplaintService.update(user_id=user["uid"], c_id=complaint_id, payload=payload)
    if not c:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Complaint not found or access unauthorized."
        )
    return c


@router.post("/complaints/{complaint_id}/fir-draft", response_model=FIRDraftResponse, summary="Generate AI-assisted FIR draft")
def generate_fir_draft(complaint_id: str, payload: Optional[FIRDraftRequest] = None, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Generates a structured FIR Draft adhering to IT Act Section 66D cybercrime formats.
    Strictly isolated to complaints owned by the authenticated Firebase UID.
    """
    try:
        notes = payload.custom_notes if payload else None
        return FIRService.generate_fir_draft(user_id=user["uid"], complaint_id=complaint_id, custom_notes=notes)
    except ValueError as ve:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(ve))
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Failed to generate FIR draft: {str(e)}"
        )
