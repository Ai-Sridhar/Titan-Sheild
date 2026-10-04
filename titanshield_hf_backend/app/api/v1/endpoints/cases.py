"""
TitanShield Case Tracking API Endpoints
Manages incident investigation cases with strict user UID isolation.
"""

from typing import List, Dict, Any
from fastapi import APIRouter, HTTPException, Depends, status
from app.schemas.case import CaseResponse, CaseStatusUpdate
from app.services.case_service import CaseService
from app.core.security import get_current_user_claims

router = APIRouter()


@router.get("/cases", response_model=List[CaseResponse], summary="List all incident tracking cases")
def get_cases(user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Lists all active tracking cases for the authenticated user.
    """
    return CaseService.get_all_cases(user_id=user["uid"])


@router.get("/cases/{case_id}", response_model=CaseResponse, summary="Get case details by ID")
def get_case(case_id: str, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Retrieves case details by ID. Returns 404 if case does not belong to the authenticated user.
    """
    case = CaseService.get_case(user_id=user["uid"], case_id=case_id)
    if not case:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Case not found or access unauthorized."
        )
    return case


@router.put("/cases/{case_id}/status", response_model=CaseResponse, summary="Update case status")
def update_case_status(case_id: str, payload: CaseStatusUpdate, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Updates the investigation workflow status of a case owned by the authenticated user.
    """
    case = CaseService.update_status(user_id=user["uid"], case_id=case_id, status=payload.status)
    if not case:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Case not found or access unauthorized."
        )
    return case
