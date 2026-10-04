"""
TitanShield Scan API Unit Tests
Verifies authentication enforcement, request validation, and ML inference output.
"""

import unittest
from unittest.mock import patch
from fastapi.testclient import TestClient
from app.main import app
from app.core.security import get_current_user_claims


class TestScan(unittest.TestCase):

    def setUp(self):
        self.client = TestClient(app)

    def test_scan_requires_authentication(self):
        """Unauthenticated requests without Authorization header must return 401."""
        response = self.client.post("/api/v1/scan", json={"url": "https://example.com"})
        self.assertEqual(response.status_code, 401)

    def test_scan_rejects_empty_url(self):
        """Malformed request payload must return 422 Unprocessable Entity."""
        # Authenticated override for payload validation test
        app.dependency_overrides[get_current_user_claims] = lambda: {"uid": "test_user_1", "email": "test@titanshield.ai"}
        try:
            response = self.client.post("/api/v1/scan", json={"url": ""})
            self.assertEqual(response.status_code, 422)
        finally:
            app.dependency_overrides.clear()

    def test_authenticated_scan_success(self):
        """Authenticated request runs real ML inference and returns complete schema."""
        test_uid = "verified_test_user_123"
        app.dependency_overrides[get_current_user_claims] = lambda: {"uid": test_uid, "email": "user@example.com"}

        try:
            response = self.client.post(
                "/api/v1/scan",
                json={"url": "https://secure.example.com/login", "source": "unit_test"}
            )
            self.assertEqual(response.status_code, 200)

            data = response.json()
            self.assertEqual(data["url"], "https://secure.example.com/login")
            self.assertIn("prediction", data)
            self.assertIn(data["prediction"], ["safe", "suspicious", "phishing"])
            self.assertIn("risk_score", data)
            self.assertGreaterEqual(data["risk_score"], 0)
            self.assertLessEqual(data["risk_score"], 100)
            self.assertIn("confidence", data)
            self.assertEqual(data["features_used"], 30)
            self.assertIn("indicators", data)
            self.assertIn("timestamp", data)
        finally:
            app.dependency_overrides.clear()


if __name__ == "__main__":
    unittest.main()
