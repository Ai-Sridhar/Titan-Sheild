"""
TitanShield Digital Evidence API Endpoints
Manages evidence vault items with strict user isolation and Firestore persistence.
"""

from typing import List, Dict, Any
from fastapi import APIRouter, HTTPException, Depends, status
from app.schemas.evidence import EvidenceCreate, EvidenceResponse
from app.services.evidence_service import EvidenceService
from app.core.security import get_current_user_claims

router = APIRouter()


@router.post("/evidence", response_model=EvidenceResponse, summary="Store a digital evidence record")
def create_evidence(payload: EvidenceCreate, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Saves suspicious URL, risk metrics, screenshot metadata, and user notes into Evidence Vault.
    Strictly associates record with authenticated Firebase UID.
    """
    try:
        return EvidenceService.create_evidence(payload, user_id=user["uid"])
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Failed to preserve evidence: {str(e)}"
        )


@router.get("/evidence", response_model=List[EvidenceResponse], summary="List all saved digital evidence")
def get_all_evidence(user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Retrieves all evidence records belonging to the authenticated user.
    """
    return EvidenceService.get_all(user_id=user["uid"])


@router.get("/evidence/{evidence_id}", response_model=EvidenceResponse, summary="Get evidence details")
def get_evidence(evidence_id: str, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Retrieves evidence item by ID. Returns 404 if item does not exist or belongs to another user.
    """
    ev = EvidenceService.get_by_id(user_id=user["uid"], ev_id=evidence_id)
    if not ev:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Evidence item not found or access unauthorized."
        )
    return ev


@router.delete("/evidence/{evidence_id}", summary="Delete an evidence record")
def delete_evidence(evidence_id: str, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Deletes evidence item belonging to the authenticated user.
    """
    success = EvidenceService.delete(user_id=user["uid"], ev_id=evidence_id)
    if not success:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Evidence item not found or unauthorized to delete."
        )
    return {"status": "deleted", "id": evidence_id}
