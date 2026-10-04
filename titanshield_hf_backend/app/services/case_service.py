"""
TitanShield Case Service
Manages incident case tracking and workflow status updates with strict user UID isolation.
"""

from typing import Dict, Any, List, Optional
from app.database.firestore import db


class CaseService:

    @staticmethod
    def get_all_cases(user_id: str) -> List[Dict[str, Any]]:
        return db.get_cases(user_id=user_id)

    @staticmethod
    def get_case(user_id: str, case_id: str) -> Optional[Dict[str, Any]]:
        return db.get_case(user_id=user_id, case_id=case_id)

    @staticmethod
    def update_status(user_id: str, case_id: str, status: str) -> Optional[Dict[str, Any]]:
        return db.update_case_status(user_id=user_id, case_id=case_id, status=status)
