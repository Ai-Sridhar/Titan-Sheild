"""
TitanShield API v1 Master Router
Assembles all version 1 endpoints: health, scan, evidence, complaints, and cases.
"""

from fastapi import APIRouter
from app.api.v1.endpoints import health, scan, evidence, complaints, cases

api_router = APIRouter()

api_router.include_router(health.router, tags=["Health"])
api_router.include_router(scan.router, tags=["Phishing Scan"])
api_router.include_router(evidence.router, tags=["Evidence Vault"])
api_router.include_router(complaints.router, tags=["Cybercrime Complaints"])
api_router.include_router(cases.router, tags=["Case Tracking"])
