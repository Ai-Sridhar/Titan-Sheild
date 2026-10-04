"""
TitanShield Security & Multi-Tenant User Isolation Tests
Verifies that User A cannot read, update, or delete User B's scans, evidence, complaints, or cases.
"""

import unittest
from unittest.mock import MagicMock
from fastapi.testclient import TestClient
from app.main import app
from app.core.security import get_current_user_claims, token_verifier
from app.database.firestore import db


class MockFirestoreClient:
    """In-memory mock of Firestore collections enforcing path scoping users/{uid}."""
    def __init__(self):
        self._store = {}

    def collection(self, name):
        return MockCollection(self._store, name)


class MockCollection:
    def __init__(self, store, path):
        self._store = store
        self._path = path

    def document(self, doc_id):
        return MockDocument(self._store, f"{self._path}/{doc_id}")


class MockDocument:
    def __init__(self, store, path):
        self._store = store
        self._path = path

    def collection(self, sub_name):
        return MockCollection(self._store, f"{self._path}/{sub_name}")

    def set(self, data):
        self._store[self._path] = dict(data)

    def get(self):
        data = self._store.get(self._path)
        mock = MagicMock()
        mock.exists = data is not None
        mock.to_dict.return_value = data
        return mock

    def update(self, updates):
        if self._path in self._store:
            self._store[self._path].update(updates)

    def delete(self):
        self._store.pop(self._path, None)


class TestSecurityAndIsolation(unittest.TestCase):

    def setUp(self):
        self.mock_client = MockFirestoreClient()
        db.set_client(self.mock_client)
        self.client = TestClient(app)

    def test_token_verifier_rejects_empty_token(self):
        with self.assertRaises(Exception):
            token_verifier.verify_token("")

    def test_token_verifier_rejects_missing_credentials(self):
        response = self.client.get("/api/v1/evidence")
        self.assertEqual(response.status_code, 401)

    def test_user_a_cannot_access_user_b_evidence(self):
        """User A must NOT be able to view or delete User B's evidence."""
        # 1. User B saves evidence
        app.dependency_overrides[get_current_user_claims] = lambda: {"uid": "user_B", "email": "user_b@test.com"}
        create_resp = self.client.post("/api/v1/evidence", json={
            "url": "https://malicious-b.com",
            "risk_level": "Critical",
            "risk_score": 95,
            "notes": "Evidence saved by User B"
        })
        self.assertEqual(create_resp.status_code, 200)
        evidence_b_id = create_resp.json()["id"]

        # 2. User A attempts to retrieve User B's evidence
        app.dependency_overrides[get_current_user_claims] = lambda: {"uid": "user_A", "email": "user_a@test.com"}
        get_resp = self.client.get(f"/api/v1/evidence/{evidence_b_id}")
        self.assertEqual(get_resp.status_code, 404)

        # 3. User A attempts to delete User B's evidence
        del_resp = self.client.delete(f"/api/v1/evidence/{evidence_b_id}")
        self.assertEqual(del_resp.status_code, 404)

    def test_user_a_cannot_access_user_b_complaint(self):
        """User A must NOT be able to view, update, or generate FIR draft for User B's complaint."""
        # 1. User B registers complaint
        app.dependency_overrides[get_current_user_claims] = lambda: {"uid": "user_B", "email": "user_b@test.com"}
        c_resp = self.client.post("/api/v1/complaints", json={
            "category": "Phishing",
            "complainant_name": "Victim B",
            "complainant_email": "victim_b@test.com",
            "description": "Unauthorized transaction after phishing link",
            "financial_loss": 50000.0,
            "suspect_url": "https://phish-bank.xyz"
        })
        self.assertEqual(c_resp.status_code, 200)
        complaint_b_id = c_resp.json()["id"]

        # 2. User A attempts to access complaint
        app.dependency_overrides[get_current_user_claims] = lambda: {"uid": "user_A", "email": "user_a@test.com"}
        get_c_resp = self.client.get(f"/api/v1/complaints/{complaint_b_id}")
        self.assertEqual(get_c_resp.status_code, 404)

        # 3. User A attempts to update complaint
        update_resp = self.client.put(f"/api/v1/complaints/{complaint_b_id}", json={"status": "Tampered"})
        self.assertEqual(update_resp.status_code, 404)

        # 4. User A attempts to generate FIR draft for User B's complaint
        fir_resp = self.client.post(f"/api/v1/complaints/{complaint_b_id}/fir-draft")
        self.assertEqual(fir_resp.status_code, 404)

    def test_user_a_cannot_access_user_b_case(self):
        """User A must NOT be able to view or update User B's case."""
        # 1. User B registers complaint which generates case
        app.dependency_overrides[get_current_user_claims] = lambda: {"uid": "user_B", "email": "user_b@test.com"}
        c_resp = self.client.post("/api/v1/complaints", json={
            "category": "Online Fraud",
            "complainant_name": "Victim B",
            "complainant_email": "b@test.com",
            "description": "Fake payment portal",
            "financial_loss": 1000.0
        })
        case_id = c_resp.json()["case_id"]

        # 2. User A attempts to access case
        app.dependency_overrides[get_current_user_claims] = lambda: {"uid": "user_A", "email": "user_a@test.com"}
        get_case_resp = self.client.get(f"/api/v1/cases/{case_id}")
        self.assertEqual(get_case_resp.status_code, 404)

        # 3. User A attempts to update case status
        put_case_resp = self.client.put(f"/api/v1/cases/{case_id}/status", json={"status": "Closed"})
        self.assertEqual(put_case_resp.status_code, 404)

    def tearDown(self):
        app.dependency_overrides.clear()


if __name__ == "__main__":
    unittest.main()
