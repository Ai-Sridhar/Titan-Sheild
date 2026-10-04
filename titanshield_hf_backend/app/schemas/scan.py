"""
TitanShield URL Scan Request and Response Schemas
"""

from typing import List, Dict, Any, Optional
from pydantic import BaseModel, Field


class ScanRequest(BaseModel):
    url: str = Field(..., description="The URL to analyze for phishing and malicious indicators")
    source: Optional[str] = Field("manual", description="Source of scan e.g. 'manual', 'sms', 'notification'")


class BatchScanRequest(BaseModel):
    urls: List[str] = Field(..., description="List of URLs to scan concurrently")
    source: Optional[str] = Field("batch", description="Source identifier")


class ScanResponse(BaseModel):
    id: Optional[str] = None
    url: str
    normalized_url: str
    domain: str
    prediction: str = Field(..., description="'safe', 'suspicious', 'phishing'")
    label: str = Field(..., description="'Safe', 'Suspicious', 'Phishing'")
    confidence: float
    risk_score: int
    risk_level: str = Field(..., description="'Low', 'Medium', 'High', 'Critical'")
    is_phishing: bool
    model_version: str
    features_used: int = 30
    features_extracted: Optional[int] = 30
    indicators: List[str] = []
    highlights: List[str] = []
    feature_dict: Optional[Dict[str, int]] = None
    timestamp: str = ""


class ScanDebugResponse(BaseModel):
    url: str
    normalized_url: str
    features_used: int
    feature_dict: Dict[str, int]
    model_expected_features: int
    model_version: str
    indicators: List[str]
    prediction: str
    confidence: float
    risk_score: int
