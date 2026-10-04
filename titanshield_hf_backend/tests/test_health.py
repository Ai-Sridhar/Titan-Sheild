"""
TitanShield Health Endpoint Unit Tests
Verifies system health check endpoint and real-time model status report.
"""

import unittest
from fastapi.testclient import TestClient
from app.main import app


class TestHealth(unittest.TestCase):

    def setUp(self):
        self.client = TestClient(app)

    def test_health_endpoint_success(self):
        response = self.client.get("/api/v1/health")
        self.assertEqual(response.status_code, 200)

        data = response.json()
        self.assertEqual(data["status"], "ok")
        self.assertEqual(data["service"], "TitanShield API")
        self.assertTrue(data["model_loaded"])
        self.assertEqual(data["feature_count"], 30)

    def test_api_info_endpoint(self):
        response = self.client.get("/api/info")
        self.assertEqual(response.status_code, 200)
        data = response.json()
        self.assertEqual(data["service"], "TitanShield API")
        self.assertEqual(data["feature_count"], 30)


if __name__ == "__main__":
    unittest.main()
