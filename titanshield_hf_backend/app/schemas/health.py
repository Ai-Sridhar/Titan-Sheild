"""
TitanShield Health Check Schema
"""

from pydantic import BaseModel


class HealthResponse(BaseModel):
    status: str
    service: str
    model_loaded: bool
    model_version: str
    feature_count: int
