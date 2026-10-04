"""
TitanShield System Health Check Endpoint
"""

from fastapi import APIRouter
from app.schemas.health import HealthResponse
from app.ml.predictor import get_predictor

router = APIRouter()


@router.get("/health", response_model=HealthResponse, summary="System health and ML model status")
def health_check():
    try:
        predictor = get_predictor()
        loaded = predictor.is_ready
        version = predictor.model_version
        feature_count = predictor.metadata.get("feature_count", 30)
    except Exception:
        loaded = False
        version = "unknown"
        feature_count = 0

    return {
        "status": "ok" if loaded else "degraded",
        "service": "TitanShield API",
        "model_loaded": loaded,
        "model_version": version,
        "feature_count": feature_count
    }
