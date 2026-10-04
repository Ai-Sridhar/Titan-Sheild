"""
TitanShield Evidence Management Service
Coordinates digital evidence vault operations with strict user UID isolation.
"""

from typing import Dict, Any, List, Optional
from app.database.firestore import db
from app.schemas.evidence import EvidenceCreate


class EvidenceService:

    @staticmethod
    def create_evidence(payload: EvidenceCreate, user_id: str) -> Dict[str, Any]:
        data = payload.model_dump()
        return db.save_evidence(user_id=user_id, evidence_data=data)

    @staticmethod
    def get_all(user_id: str) -> List[Dict[str, Any]]:
        return db.get_all_evidence(user_id=user_id)

    @staticmethod
    def get_by_id(user_id: str, ev_id: str) -> Optional[Dict[str, Any]]:
        return db.get_evidence(user_id=user_id, ev_id=ev_id)

    @staticmethod
    def delete(user_id: str, ev_id: str) -> bool:
        return db.delete_evidence(user_id=user_id, ev_id=ev_id)
