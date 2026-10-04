"""
TitanShield Model Verification Tests
Verifies model presence, serialization integrity, feature count, and predictor inference.
"""

import os
import unittest
from app.core.config import settings
from app.ml.predictor import get_predictor, PhishingPredictor
from app.ml.model_validator import validate_ml_pipeline


class TestModel(unittest.TestCase):

    def test_model_file_exists(self):
        self.assertTrue(os.path.exists(settings.MODEL_PATH), f"Model missing at {settings.MODEL_PATH}")

    def test_feature_schema_exists(self):
        self.assertTrue(os.path.exists(settings.FEATURE_SCHEMA_PATH), f"Schema missing at {settings.FEATURE_SCHEMA_PATH}")

    def test_pipeline_validation(self):
        report = validate_ml_pipeline()
        self.assertEqual(report["status"], "valid")
        self.assertEqual(report["feature_count"], 30)
        self.assertIn("GradientBoosting", report["model_type"])

    def test_predictor_initialization(self):
        predictor = get_predictor()
        self.assertTrue(predictor.is_ready)
        self.assertEqual(len(predictor.feature_names), 30)

    def test_predictor_real_inference(self):
        predictor = get_predictor()
        res = predictor.predict("https://example.com/test-account")

        self.assertIn("prediction", res)
        self.assertIn("risk_score", res)
        self.assertIn("confidence", res)
        self.assertIn(res["prediction"], ["safe", "suspicious", "phishing"])
        self.assertGreaterEqual(res["risk_score"], 0)
        self.assertLessEqual(res["risk_score"], 100)
        self.assertEqual(res["features_used"], 30)


if __name__ == "__main__":
    unittest.main()
