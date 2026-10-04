"""
TitanShield FastAPI Backend Application
Production REST API for real-time phishing detection, evidence vault, cybercrime complaints, and case tracking.
"""

from contextlib import asynccontextmanager
from fastapi import FastAPI, Request, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.exceptions import RequestValidationError
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.core.config import settings
from app.api.v1.router import api_router
from app.ml.model_validator import validate_ml_pipeline
from app.ml.predictor import get_predictor


@asynccontextmanager
async def lifespan(app: FastAPI):
    """
    Application startup and shutdown lifecycle management.
    Validates machine learning model, feature schema, and feature ordering on startup.
    Fails startup clearly if any validation fails.
    """
    print("\n" + "=" * 60)
    print("        TITANSHIELD BACKEND INITIALIZATION")
    print("=" * 60)

    # Strict ML Pipeline Validation
    try:
        report = validate_ml_pipeline()
        predictor = get_predictor()
        print(f"ML Model:          {report['model_type']}")
        print(f"Features:          {report['feature_count']} features matching UCI schema")
        print(f"Feature Ordering:  VERIFIED")
        print(f"Model Version:     {predictor.model_version}")
        print("ML Status:         ONLINE & READY")
    except Exception as e:
        print(f"[FATAL ERROR] ML Pipeline Validation Failed: {str(e)}")
        raise RuntimeError(f"Startup aborted due to ML validation failure: {str(e)}") from e

    print("=" * 60 + "\n")

    yield

    print("[TitanShield Backend] Shutdown complete.")


app = FastAPI(
    title=settings.PROJECT_NAME,
    description=settings.PROJECT_DESCRIPTION,
    version=settings.VERSION,
    lifespan=lifespan,
    docs_url="/docs",
    redoc_url="/redoc",
    openapi_url="/openapi.json"
)

# CORS Configuration for Flutter Mobile (Android/iOS) and Web Clients
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE", "OPTIONS", "HEAD"],
    allow_headers=["*"],
    expose_headers=["*"],
    max_age=86400
)

# Production Error Handling: Sanitize and prevent stack trace or path exposure
@app.exception_handler(StarletteHTTPException)
async def custom_http_exception_handler(request: Request, exc: StarletteHTTPException):
    return JSONResponse(
        status_code=exc.status_code,
        content={
            "error": True,
            "status_code": exc.status_code,
            "message": exc.detail
        },
        headers=getattr(exc, "headers", None)
    )


@app.exception_handler(RequestValidationError)
async def validation_exception_handler(request: Request, exc: RequestValidationError):
    errors = []
    for err in exc.errors():
        field = " -> ".join([str(loc) for loc in err.get("loc", []) if loc != "body"])
        errors.append({"field": field or "body", "issue": err.get("msg")})

    return JSONResponse(
        status_code=422,
        content={
            "error": True,
            "status_code": 422,
            "message": "Validation error in request payload",
            "details": errors
        }
    )


@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    # Log internal error without leaking stack trace or file paths to client
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={
            "error": True,
            "status_code": status.HTTP_500_INTERNAL_SERVER_ERROR,
            "message": "Internal server error occurred. Please contact support."
        }
    )


# Register API v1 routes
app.include_router(api_router, prefix=settings.API_V1_STR)


@app.get("/api/info", summary="Backend API Information")
def api_info():
    predictor = get_predictor()
    return {
        "service": settings.PROJECT_NAME,
        "version": settings.VERSION,
        "docs": "/docs",
        "api_v1_base": settings.API_V1_STR,
        "model_loaded": predictor.is_ready,
        "feature_count": 30
    }
