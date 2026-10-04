"""
TitanShield 30-Feature Extractor Unit Tests
Verifies feature count, schema ordering, value range, and determinism.
"""

import json
import unittest
from app.core.config import settings
from app.ml.feature_extractor import URLFeatureExtractor


class TestFeatures(unittest.TestCase):

    def setUp(self):
        with open(settings.FEATURE_SCHEMA_PATH, "r", encoding="utf-8") as f:
            self.schema = json.load(f)

    def test_feature_count_is_30(self):
        extractor = URLFeatureExtractor("https://example.org/path/test?a=1")
        features = extractor.extract_features()
        self.assertEqual(len(features), 30)

    def test_feature_ordering_matches_schema(self):
        extractor = URLFeatureExtractor("https://secure.example.com")
        self.assertEqual(URLFeatureExtractor.FEATURE_NAMES, self.schema["features"])

    def test_feature_value_ranges(self):
        urls = [
            "https://www.wikipedia.org",
            "http://192.168.1.100/admin/login.php",
            "https://bit.ly/3xyz-claim-reward",
            "https://account-verify-login.suspicious-domain.xyz"
        ]
        for u in urls:
            extractor = URLFeatureExtractor(u)
            features = extractor.extract_features()
            self.assertEqual(len(features), 30)
            for val in features:
                self.assertIn(val, [-1, 0, 1], f"Feature value {val} not in {-1, 0, 1} for URL {u}")

    def test_deterministic_extraction(self):
        target = "https://sub.domain.example.com:8080/path/to/page?q=query#section"
        f1 = URLFeatureExtractor(target).extract_features()
        f2 = URLFeatureExtractor(target).extract_features()
        self.assertEqual(f1, f2)

    def test_ip_address_detection(self):
        extractor = URLFeatureExtractor("http://192.168.1.1/login")
        self.assertTrue(extractor.is_ip())
        self.assertEqual(extractor.f_using_ip(), -1)

    def test_shortener_detection(self):
        extractor = URLFeatureExtractor("https://bit.ly/xyz123")
        self.assertEqual(extractor.f_short_url(), -1)


if __name__ == "__main__":
    unittest.main()
