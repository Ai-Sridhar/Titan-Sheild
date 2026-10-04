"""
TitanShield Backend Configuration Settings
Self-contained configuration for local execution and Hugging Face Spaces deployment.
"""

import os
from pathlib import Path
from typing import List


class Settings:
    PROJECT_NAME: str = "TitanShield API"
    PROJECT_DESCRIPTION: str = "AI-Integrated System for Real-Time Phishing Detection, Digital Safety, and Smart Cybercrime Reporting"
    VERSION: str = "1.0.0"
    API_V1_STR: str = "/api/v1"

    # Base deployment directory (titanshield_hf_backend)
    BASE_DIR: Path = Path(__file__).resolve().parent.parent.parent

    # Host & Port (Hugging Face Spaces dynamically assigns PORT=7860)
    HOST: str = os.getenv("HOST", "0.0.0.0")
    PORT: int = int(os.getenv("PORT", "7860"))

    # Relative paths within self-contained package
    MODEL_DIR: Path = BASE_DIR / "model"
    MODEL_PATH: str = os.getenv("MODEL_PATH", str(MODEL_DIR / "phishing_model.pkl"))
    FEATURE_SCHEMA_PATH: str = os.getenv("FEATURE_SCHEMA_PATH", str(MODEL_DIR / "feature_schema.json"))
    MODEL_METADATA_PATH: str = os.getenv("MODEL_METADATA_PATH", str(MODEL_DIR / "model_metadata.json"))

    # Environment
    ENVIRONMENT: str = os.getenv("ENVIRONMENT", "production")
    DEBUG: bool = os.getenv("DEBUG", "false").lower() in ("true", "1")

    # Firebase Admin SDK Configuration (Supplied via Hugging Face Secrets or Environment)
    FIREBASE_PROJECT_ID: str = os.getenv("FIREBASE_PROJECT_ID", "")
    FIREBASE_CLIENT_EMAIL: str = os.getenv("FIREBASE_CLIENT_EMAIL", "")
    FIREBASE_PRIVATE_KEY: str = os.getenv("FIREBASE_PRIVATE_KEY", "")
    FIREBASE_CREDENTIALS_JSON: str = os.getenv("FIREBASE_CREDENTIALS_JSON", "")
    FIREBASE_CREDENTIALS_PATH: str = os.getenv("FIREBASE_CREDENTIALS_PATH", "")

    # CORS configuration
    CORS_ORIGINS: List[str] = ["*"]


settings = Settings()
