"""
TitanShield Scan Service
Coordinates feature extraction, ML inference, and user-isolated scan persistence.
"""

from typing import Dict, Any, List, Optional
from app.ml.predictor import get_predictor
from app.database.firestore import db


class ScanService:

    @staticmethod
    def scan_url(url: str, user_id: str, source: str = "manual") -> Dict[str, Any]:
        predictor = get_predictor()
        res = predictor.predict(url)
        res["source"] = source
        saved = db.save_scan(user_id=user_id, scan_data=res)
        return saved

    @staticmethod
    def scan_batch(urls: List[str], user_id: str, source: str = "batch") -> List[Dict[str, Any]]:
        results = []
        for u in urls:
            if u and u.strip():
                try:
                    res = ScanService.scan_url(url=u.strip(), user_id=user_id, source=source)
                    results.append(res)
                except Exception as e:
                    results.append({
                        "url": u,
                        "error": str(e),
                        "prediction": "error",
                        "label": "Error",
                        "risk_score": 0,
                        "risk_level": "Unknown"
                    })
        return results

    @staticmethod
    def get_recent_scans(user_id: str, limit: int = 50) -> List[Dict[str, Any]]:
        return db.get_scans(user_id=user_id, limit=limit)

    @staticmethod
    def get_scan_by_id(user_id: str, scan_id: str) -> Optional[Dict[str, Any]]:
        return db.get_scan(user_id=user_id, scan_id=scan_id)
