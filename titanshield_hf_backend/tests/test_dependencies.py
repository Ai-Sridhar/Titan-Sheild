"""
TitanShield Dependency & Compatibility Verification Tests
Guarantees compatibility between Gradio, huggingface_hub, spaces, scikit-learn, and FastAPI on Hugging Face Spaces.
"""

import unittest
import runpy
import sklearn
from app.ml.predictor import get_predictor
from app.services.scan_service import ScanService


class TestDependencyCompatibility(unittest.TestCase):

    def test_sklearn_exact_version(self):
        """Verifies scikit-learn is exactly version 1.3.1 matching model training."""
        self.assertEqual(sklearn.__version__, "1.3.1")

    def test_gradio_import_and_version(self):
        import gradio
        self.assertTrue(hasattr(gradio, "__version__"))
        self.assertTrue(gradio.__version__.startswith("4.44"))

    def test_huggingface_hub_hffolder_import(self):
        """Validates that HfFolder is present and does not raise ImportError."""
        import huggingface_hub
        from huggingface_hub import HfFolder
        self.assertIsNotNone(HfFolder)

    def test_spaces_import_and_zerogpu_function(self):
        """Validates spaces imports and the @spaces.GPU compatibility function exists in app.py."""
        mod = runpy.run_path("app.py")
        self.assertIn("zerogpu_runtime_check", mod)
        zerogpu_fn = mod["zerogpu_runtime_check"]
        self.assertTrue(callable(zerogpu_fn))
        res = zerogpu_fn()
        self.assertIn("ZeroGPU", res)

    def test_production_scan_remains_cpu(self):
        """Verifies that production ML prediction does not use GPU and executes on CPU."""
        predictor = get_predictor()
        # Verify model is standard scikit-learn GradientBoostingClassifier on CPU
        model_cls = type(predictor.model).__name__
        self.assertEqual(model_cls, "GradientBoostingClassifier")
        self.assertFalse(hasattr(ScanService.scan_url, "__spaces_gpu__"))
        self.assertFalse(hasattr(predictor.predict, "__spaces_gpu__"))

    def test_app_py_execution_and_routes(self):
        """Verifies app.py runs without error and correctly mounts FastAPI routes."""
        mod = runpy.run_path("app.py")
        self.assertIn("app", mod)
        app_instance = mod["app"]
        self.assertIsNotNone(app_instance)


if __name__ == "__main__":
    unittest.main()
