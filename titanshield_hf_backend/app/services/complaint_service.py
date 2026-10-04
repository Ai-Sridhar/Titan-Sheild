"""
TitanShield Complaint Service
Coordinates cybercrime complaint registration and status tracking with strict user UID isolation.
"""

from typing import Dict, Any, List, Optional
from app.database.firestore import db
from app.schemas.complaint import ComplaintCreate, ComplaintUpdate


class ComplaintService:

    @staticmethod
    def create_complaint(payload: ComplaintCreate, user_id: str) -> Dict[str, Any]:
        data = payload.model_dump()
        return db.save_complaint(user_id=user_id, complaint_data=data)

    @staticmethod
    def get_all(user_id: str) -> List[Dict[str, Any]]:
        return db.get_complaints(user_id=user_id)

    @staticmethod
    def get_by_id(user_id: str, c_id: str) -> Optional[Dict[str, Any]]:
        return db.get_complaint(user_id=user_id, c_id=c_id)

    @staticmethod
    def update(user_id: str, c_id: str, payload: ComplaintUpdate) -> Optional[Dict[str, Any]]:
        updates = {k: v for k, v in payload.model_dump().items() if v is not None}
        return db.update_complaint(user_id=user_id, c_id=c_id, updates=updates)
