"""
TitanShield ML Predictor Module
Loads the real Gradient Boosting model and computes predictions, confidence, and risk scores.
Strictly runs model inference on CPU without allowlists or hardcoded predictions.
"""

import os
import json
import pickle
import numpy as np
import pandas as pd
from datetime import datetime, timezone
from typing import Dict, Any, List, Optional
from app.core.config import settings
from app.ml.feature_extractor import URLFeatureExtractor


class PhishingPredictor:
    """
    Inference engine for TitanShield URL phishing detection.
    Executes real GradientBoostingClassifier on the canonical 30 features.
    """

    def __init__(self, model_path: Optional[str] = None, metadata_path: Optional[str] = None):
        self.model_path = model_path or settings.MODEL_PATH
        self.metadata_path = metadata_path or settings.MODEL_METADATA_PATH
        self.model = None
        self.metadata = {}
        self.feature_names = URLFeatureExtractor.FEATURE_NAMES
        self._load_model()
        self._load_metadata()

    def _load_model(self):
        """Load serialized GradientBoosting model artifact from relative path."""
        if not os.path.exists(self.model_path):
            raise FileNotFoundError(f"Model file not found at: {self.model_path}")

        try:
            with open(self.model_path, "rb") as f:
                self.model = pickle.load(f)

            # Validate model attributes
            n_features = getattr(self.model, "n_features_in_", None)
            if n_features != 30:
                raise ValueError(f"Model expected 30 features, but has {n_features}")

            # Verify model type
            model_type = type(self.model).__name__
            if "GradientBoosting" not in model_type:
                raise TypeError(f"Expected GradientBoosting model, got {model_type}")

        except Exception as e:
            self.model = None
            raise RuntimeError(f"Failed to load or validate TitanShield model: {str(e)}") from e

    def _load_metadata(self):
        """Load model metadata JSON if available."""
        if os.path.exists(self.metadata_path):
            try:
                with open(self.metadata_path, "r", encoding="utf-8") as f:
                    self.metadata = json.load(f)
            except Exception as e:
                self.metadata = {
                    "model_name": "TitanShield-GBM-30",
                    "version": "1.0.0",
                    "algorithm": "Gradient Boosting Classifier",
                    "feature_count": 30
                }

    @property
    def is_ready(self) -> bool:
        return self.model is not None

    @property
    def model_version(self) -> str:
        return self.metadata.get("version", "1.0.0")

    def predict(self, url: str) -> Dict[str, Any]:
        """
        Analyze a URL through real feature extraction and model inference.
        Returns complete structured telemetry and risk classification.
        """
        if not self.is_ready:
            raise RuntimeError("TitanShield ML model is not loaded.")

        extractor = URLFeatureExtractor(url)
        features = extractor.extract_features()

        if len(features) != 30:
            raise ValueError(f"Feature extractor produced {len(features)} features, expected 30")

        # Format input feature vector with exact column names if expected by model
        if hasattr(self.model, "feature_names_in_"):
            x_input = pd.DataFrame([features], columns=self.model.feature_names_in_)
        else:
            x_input = pd.DataFrame([features], columns=self.feature_names)

        # Real GradientBoostingClassifier probability inference:
        # Classes: [-1 (phishing), 1 (safe)]
        proba = self.model.predict_proba(x_input)[0]
        classes = list(self.model.classes_)

        if -1 in classes and 1 in classes:
            idx_phish = classes.index(-1)
            idx_safe = classes.index(1)
            phishing_prob = float(proba[idx_phish])
            safe_prob = float(proba[idx_safe])
        else:
            phishing_prob = float(proba[0])
            safe_prob = float(proba[1])

        # Calculate continuous Risk Score (0 - 100) based on model phishing probability
        risk_score = int(round(phishing_prob * 100))
        risk_score = max(0, min(100, risk_score))

        # Classification thresholds
        if risk_score >= 70:
            prediction = "phishing"
            label = "Phishing"
            risk_level = "Critical" if risk_score >= 85 else "High"
            confidence = round(phishing_prob, 4)
            is_phishing = True
        elif risk_score >= 35:
            prediction = "suspicious"
            label = "Suspicious"
            risk_level = "High" if risk_score >= 50 else "Medium"
            confidence = round(max(phishing_prob, safe_prob), 4)
            is_phishing = False
        else:
            prediction = "safe"
            label = "Safe"
            risk_level = "Low"
            confidence = round(safe_prob, 4)
            is_phishing = False

        return {
            "url": extractor.raw_url,
            "normalized_url": extractor.normalized_url,
            "domain": extractor.hostname,
            "prediction": prediction,
            "label": label,
            "confidence": confidence,
            "risk_score": risk_score,
            "risk_level": risk_level,
            "is_phishing": is_phishing,
            "model_version": self.model_version,
            "features_used": len(features),
            "features_extracted": len(features),
            "indicators": list(extractor.indicators),
            "highlights": list(extractor.highlights),
            "feature_dict": extractor.get_feature_dict(),
            "timestamp": datetime.now(timezone.utc).isoformat()
        }


# Singleton instance
_predictor_instance: Optional[PhishingPredictor] = None


def get_predictor() -> PhishingPredictor:
    global _predictor_instance
    if _predictor_instance is None:
        _predictor_instance = PhishingPredictor()
    return _predictor_instance
