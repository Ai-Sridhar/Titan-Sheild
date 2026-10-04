"""
TitanShield Firestore Data Layer
Production persistence engine utilizing Google Cloud Firestore.
Strictly enforces multi-tenant user isolation using authenticated Firebase UIDs.
Data hierarchy:
  users/{uid}/scans/{scanId}
  users/{uid}/evidence/{evidenceId}
  users/{uid}/complaints/{complaintId}
  users/{uid}/cases/{caseId}
  users/{uid}/fir_drafts/{firId}
"""

import uuid
from datetime import datetime, timezone
from typing import Dict, Any, List, Optional
import firebase_admin
from firebase_admin import firestore


class FirestoreDatabase:
    """
    Cloud Firestore storage engine for TitanShield.
    Enforces strict scoping by verified Firebase UID for all operations.
    """

    def __init__(self):
        self._db = None

    @property
    def client(self):
        if self._db is None:
            if firebase_admin._apps:
                try:
                    self._db = firestore.client()
                except Exception as e:
                    self._db = None
        return self._db

    def set_client(self, client):
        """Allows injecting a test client for automated unit tests."""
        self._db = client

    # ---------------- Scans (users/{uid}/scans/{id}) ----------------
    def save_scan(self, user_id: str, scan_data: Dict[str, Any]) -> Dict[str, Any]:
        if not user_id:
            raise ValueError("Authenticated user UID is required.")

        scan_id = scan_data.get("id") or str(uuid.uuid4())
        scan_data["id"] = scan_id
        scan_data["user_id"] = user_id
        scan_data.setdefault("timestamp", datetime.now(timezone.utc).isoformat())

        if self.client:
            doc_ref = self.client.collection("users").document(user_id).collection("scans").document(scan_id)
            doc_ref.set(scan_data)

        return scan_data

    def get_scans(self, user_id: str, limit: int = 50) -> List[Dict[str, Any]]:
        if not user_id:
            raise ValueError("Authenticated user UID is required.")

        if self.client:
            docs = (
                self.client.collection("users")
                .document(user_id)
                .collection("scans")
                .order_by("timestamp", direction=firestore.Query.DESCENDING)
                .limit(limit)
                .stream()
            )
            return [doc.to_dict() for doc in docs]

        return []

    def get_scan(self, user_id: str, scan_id: str) -> Optional[Dict[str, Any]]:
        if not user_id or not scan_id:
            return None

        if self.client:
            doc = (
                self.client.collection("users")
                .document(user_id)
                .collection("scans")
                .document(scan_id)
                .get()
            )
            return doc.to_dict() if doc.exists else None

        return None

    # ---------------- Evidence (users/{uid}/evidence/{id}) ----------------
    def save_evidence(self, user_id: str, evidence_data: Dict[str, Any]) -> Dict[str, Any]:
        if not user_id:
            raise ValueError("Authenticated user UID is required.")

        ev_id = evidence_data.get("id") or str(uuid.uuid4())
        evidence_data["id"] = ev_id
        evidence_data["user_id"] = user_id
        evidence_data.setdefault("created_at", datetime.now(timezone.utc).isoformat())

        if self.client:
            doc_ref = self.client.collection("users").document(user_id).collection("evidence").document(ev_id)
            doc_ref.set(evidence_data)

        return evidence_data

    def get_all_evidence(self, user_id: str) -> List[Dict[str, Any]]:
        if not user_id:
            raise ValueError("Authenticated user UID is required.")

        if self.client:
            docs = (
                self.client.collection("users")
                .document(user_id)
                .collection("evidence")
                .order_by("created_at", direction=firestore.Query.DESCENDING)
                .stream()
            )
            return [doc.to_dict() for doc in docs]

        return []

    def get_evidence(self, user_id: str, ev_id: str) -> Optional[Dict[str, Any]]:
        if not user_id or not ev_id:
            return None

        if self.client:
            doc = (
                self.client.collection("users")
                .document(user_id)
                .collection("evidence")
                .document(ev_id)
                .get()
            )
            return doc.to_dict() if doc.exists else None

        return None

    def delete_evidence(self, user_id: str, ev_id: str) -> bool:
        if not user_id or not ev_id:
            return False

        if self.client:
            doc_ref = self.client.collection("users").document(user_id).collection("evidence").document(ev_id)
            doc = doc_ref.get()
            if doc.exists:
                doc_ref.delete()
                return True
            return False

        return False

    # ---------------- Complaints (users/{uid}/complaints/{id}) ----------------
    def save_complaint(self, user_id: str, complaint_data: Dict[str, Any]) -> Dict[str, Any]:
        if not user_id:
            raise ValueError("Authenticated user UID is required.")

        c_id = complaint_data.get("id") or str(uuid.uuid4())
        complaint_data["id"] = c_id
        complaint_data["user_id"] = user_id
        now = datetime.now(timezone.utc).isoformat()
        complaint_data.setdefault("created_at", now)
        complaint_data["updated_at"] = now
        complaint_data.setdefault("status", "Draft")

        # Automatically create linked tracking case
        case_id = str(uuid.uuid4())
        case_entry = {
            "id": case_id,
            "complaint_id": c_id,
            "user_id": user_id,
            "title": f"{complaint_data.get('category', 'Incident')} - {complaint_data.get('suspect_url', 'Suspicious Activity')}",
            "category": complaint_data.get("category", "Phishing"),
            "status": "Ready for Submission",
            "loss_amount": complaint_data.get("financial_loss", 0.0),
            "created_at": now,
            "updated_at": now
        }
        complaint_data["case_id"] = case_id

        if self.client:
            self.client.collection("users").document(user_id).collection("complaints").document(c_id).set(complaint_data)
            self.client.collection("users").document(user_id).collection("cases").document(case_id).set(case_entry)

        return complaint_data

    def get_complaints(self, user_id: str) -> List[Dict[str, Any]]:
        if not user_id:
            raise ValueError("Authenticated user UID is required.")

        if self.client:
            docs = (
                self.client.collection("users")
                .document(user_id)
                .collection("complaints")
                .order_by("created_at", direction=firestore.Query.DESCENDING)
                .stream()
            )
            return [doc.to_dict() for doc in docs]

        return []

    def get_complaint(self, user_id: str, c_id: str) -> Optional[Dict[str, Any]]:
        if not user_id or not c_id:
            return None

        if self.client:
            doc = (
                self.client.collection("users")
                .document(user_id)
                .collection("complaints")
                .document(c_id)
                .get()
            )
            return doc.to_dict() if doc.exists else None

        return None

    def update_complaint(self, user_id: str, c_id: str, updates: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        if not user_id or not c_id:
            return None

        if self.client:
            doc_ref = self.client.collection("users").document(user_id).collection("complaints").document(c_id)
            doc = doc_ref.get()
            if not doc.exists:
                return None
            updates["updated_at"] = datetime.now(timezone.utc).isoformat()
            doc_ref.update(updates)
            updated_doc = doc_ref.get()
            return updated_doc.to_dict()

        return None

    # ---------------- FIR Drafts (users/{uid}/fir_drafts/{id}) ----------------
    def save_fir_draft(self, user_id: str, fir_data: Dict[str, Any]) -> Dict[str, Any]:
        if not user_id:
            raise ValueError("Authenticated user UID is required.")

        fir_id = fir_data.get("id") or str(uuid.uuid4())
        fir_data["id"] = fir_id
        fir_data["user_id"] = user_id
        now = datetime.now(timezone.utc).isoformat()
        fir_data.setdefault("created_at", now)
        fir_data["updated_at"] = now

        if self.client:
            self.client.collection("users").document(user_id).collection("fir_drafts").document(fir_id).set(fir_data)

        return fir_data

    def get_fir_draft(self, user_id: str, fir_id: str) -> Optional[Dict[str, Any]]:
        if not user_id or not fir_id:
            return None

        if self.client:
            doc = (
                self.client.collection("users")
                .document(user_id)
                .collection("fir_drafts")
                .document(fir_id)
                .get()
            )
            return doc.to_dict() if doc.exists else None

        return None

    # ---------------- Cases (users/{uid}/cases/{id}) ----------------
    def get_cases(self, user_id: str) -> List[Dict[str, Any]]:
        if not user_id:
            raise ValueError("Authenticated user UID is required.")

        if self.client:
            docs = (
                self.client.collection("users")
                .document(user_id)
                .collection("cases")
                .order_by("created_at", direction=firestore.Query.DESCENDING)
                .stream()
            )
            return [doc.to_dict() for doc in docs]

        return []

    def get_case(self, user_id: str, case_id: str) -> Optional[Dict[str, Any]]:
        if not user_id or not case_id:
            return None

        if self.client:
            doc = (
                self.client.collection("users")
                .document(user_id)
                .collection("cases")
                .document(case_id)
                .get()
            )
            return doc.to_dict() if doc.exists else None

        return None

    def update_case_status(self, user_id: str, case_id: str, status: str) -> Optional[Dict[str, Any]]:
        if not user_id or not case_id:
            return None

        if self.client:
            doc_ref = self.client.collection("users").document(user_id).collection("cases").document(case_id)
            doc = doc_ref.get()
            if not doc.exists:
                return None
            updates = {
                "status": status,
                "updated_at": datetime.now(timezone.utc).isoformat()
            }
            doc_ref.update(updates)
            updated_doc = doc_ref.get()
            return updated_doc.to_dict()

        return None


# Global singleton instance
db = FirestoreDatabase()
