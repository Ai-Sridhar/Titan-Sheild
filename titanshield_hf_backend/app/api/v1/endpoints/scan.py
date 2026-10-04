"""
TitanShield Real-Time Phishing Scan API Endpoints
Extracts 30 canonical features and executes real GradientBoostingClassifier.
Strictly requires Firebase ID token Bearer authentication.
"""

from typing import List, Dict, Any
from fastapi import APIRouter, HTTPException, Query, Depends, status
from app.schemas.scan import ScanRequest, BatchScanRequest, ScanResponse, ScanDebugResponse
from app.services.scan_service import ScanService
from app.ml.feature_extractor import URLFeatureExtractor
from app.ml.predictor import get_predictor
from app.core.security import get_current_user_claims

router = APIRouter()


@router.post("/scan", response_model=ScanResponse, summary="Scan a single URL for phishing threats")
def scan_url(payload: ScanRequest, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Analyzes a URL using the TitanShield ML Phishing Detection Engine.
    Requires verified Firebase ID token in Authorization header.
    Extracts 30 canonical features and computes real prediction, confidence, and risk score.
    """
    if not payload.url or not payload.url.strip():
        raise HTTPException(
            status_code=422,
            detail="URL field cannot be empty."
        )

    try:
        result = ScanService.scan_url(
            url=payload.url.strip(),
            user_id=user["uid"],
            source=payload.source or "manual"
        )
        return result
    except ValueError as ve:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(ve))
    except Exception as e:
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail=f"Phishing analysis failed: {str(e)}")


@router.post("/scan/batch", response_model=List[ScanResponse], summary="Batch scan multiple URLs")
def batch_scan(payload: BatchScanRequest, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Analyzes a batch of URLs sequentially and records results under the verified user UID.
    """
    if not payload.urls:
        raise HTTPException(
            status_code=422,
            detail="URLs list cannot be empty."
        )

    try:
        results = ScanService.scan_batch(
            urls=payload.urls,
            user_id=user["uid"],
            source=payload.source or "batch"
        )
        return results
    except Exception as e:
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail=f"Batch scan failed: {str(e)}")


@router.get("/scans", response_model=List[ScanResponse], summary="Retrieve recent scan history")
def get_scans(limit: int = Query(50, ge=1, le=200), user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Fetches scan history strictly scoped to the authenticated user.
    """
    return ScanService.get_recent_scans(user_id=user["uid"], limit=limit)


@router.get("/scans/{scan_id}", response_model=ScanResponse, summary="Get details for a specific scan")
def get_scan(scan_id: str, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Retrieves a single scan result. Enforces user isolation.
    """
    scan = ScanService.get_scan_by_id(user_id=user["uid"], scan_id=scan_id)
    if not scan:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Scan record not found or access unauthorized.")
    return scan


@router.post("/scan/debug", response_model=ScanDebugResponse, summary="Debug feature extraction and model telemetry")
def scan_debug(payload: ScanRequest, user: Dict[str, Any] = Depends(get_current_user_claims)):
    """
    Diagnostics endpoint returning raw 30-feature vector and model internals.
    Requires authentication.
    """
    if not payload.url or not payload.url.strip():
        raise HTTPException(status_code=422, detail="URL cannot be empty.")

    try:
        extractor = URLFeatureExtractor(payload.url.strip())
        features = extractor.extract_features()
        predictor = get_predictor()
        pred_res = predictor.predict(payload.url.strip())

        return {
            "url": payload.url.strip(),
            "normalized_url": extractor.normalized_url,
            "features_used": len(features),
            "feature_dict": extractor.get_feature_dict(),
            "model_expected_features": 30,
            "model_version": predictor.model_version,
            "indicators": extractor.indicators,
            "prediction": pred_res["prediction"],
            "confidence": pred_res["confidence"],
            "risk_score": pred_res["risk_score"]
        }
    except Exception as e:
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail=f"Debug scan failed: {str(e)}")
