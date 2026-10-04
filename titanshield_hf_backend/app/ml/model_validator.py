"""
TitanShield Model & Feature Pipeline Validation
Performs comprehensive validation of model file, feature schema, feature ordering, and determinism.
Raises RuntimeError on any validation failure to ensure fail-fast startup behavior.
"""

import os
import json
import pickle
from typing import Dict, Any
from app.core.config import settings
from app.ml.feature_extractor import URLFeatureExtractor


def validate_ml_pipeline() -> Dict[str, Any]:
    """
    Validates the entire machine learning pipeline:
    1. Checks model artifact existence and accessibility
    2. Loads model and validates GradientBoostingClassifier type
    3. Verifies expected 30 features count
    4. Validates feature schema existence and schema count
    5. Validates exact feature ordering match between schema and model
    6. Verifies deterministic 30-feature extraction
    """
    # 1. Check model exists
    if not os.path.exists(settings.MODEL_PATH):
        raise RuntimeError(f"[FATAL] Phishing model file does not exist at: {settings.MODEL_PATH}")

    # 2. Check feature schema exists
    if not os.path.exists(settings.FEATURE_SCHEMA_PATH):
        raise RuntimeError(f"[FATAL] Feature schema file does not exist at: {settings.FEATURE_SCHEMA_PATH}")

    # 3. Load feature schema
    with open(settings.FEATURE_SCHEMA_PATH, "r", encoding="utf-8") as f:
        schema = json.load(f)

    schema_features = schema.get("features", [])
    if len(schema_features) != 30:
        raise RuntimeError(f"[FATAL] Feature schema must define exactly 30 features, found: {len(schema_features)}")

    # 4. Load model
    try:
        with open(settings.MODEL_PATH, "rb") as f:
            model = pickle.load(f)
    except Exception as e:
        raise RuntimeError(f"[FATAL] Failed to load model pickle from {settings.MODEL_PATH}: {str(e)}") from e

    # 5. Check model type
    model_type = type(model).__name__
    if "GradientBoosting" not in model_type:
        raise RuntimeError(f"[FATAL] Invalid model type: {model_type}. Expected GradientBoostingClassifier.")

    # 6. Check feature count
    n_features = getattr(model, "n_features_in_", None)
    if n_features != 30:
        raise RuntimeError(f"[FATAL] Model expects {n_features} features, but exactly 30 are required.")

    # 7. Check feature ordering
    if hasattr(model, "feature_names_in_"):
        model_features = list(model.feature_names_in_)
        if model_features != schema_features:
            raise RuntimeError(
                f"[FATAL] Feature ordering mismatch between model and schema!\n"
                f"Model features:  {model_features}\n"
                f"Schema features: {schema_features}"
            )

    # 8. Test deterministic feature extraction
    test_url = "https://example.com/test-path?param=value"
    extractor1 = URLFeatureExtractor(test_url)
    vec1 = extractor1.extract_features()

    extractor2 = URLFeatureExtractor(test_url)
    vec2 = extractor2.extract_features()

    if len(vec1) != 30 or len(vec2) != 30:
        raise RuntimeError(f"[FATAL] Feature extractor produced invalid vector length: {len(vec1)}")

    if vec1 != vec2:
        raise RuntimeError("[FATAL] Feature extractor is non-deterministic for identical URL input!")

    return {
        "status": "valid",
        "model_type": model_type,
        "feature_count": 30,
        "features": schema_features,
        "model_path": settings.MODEL_PATH
    }


if __name__ == "__main__":
    report = validate_ml_pipeline()
    print("Model validation passed successfully:", report)
