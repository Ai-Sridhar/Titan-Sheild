# Hugging Face Space Deployment Specification

This guide describes the architecture and configuration settings for hosting `titanshield_hf_backend` on **Hugging Face Spaces**.

---

## 1. Space Configuration

| Parameter | Recommended Value | Notes |
|:---|:---|:---|
| **Space SDK** | `Gradio` | Native Python runtime, zero Docker overhead |
| **Hardware** | `ZeroGPU` or `CPU basic (2 vCPU · 16GB)` | Free tier compatible |
| **Visibility** | `Public` or `Private` | Public recommended for production Flutter access |
| **Port** | `7860` | Hugging Face default, handled automatically in `app.py` |
| **Entrypoint** | `app.py` | Located at root of uploaded files |

---

## 2. ZeroGPU & CPU Optimization

- The TitanShield phishing detection engine uses a classical Scikit-Learn `GradientBoostingClassifier`.
- Inference executes entirely on CPU with sub-2 millisecond latency.
- The `spaces` Python SDK is hooked into `app.py` as an optional compatibility layer.
- **Zero GPU quota is consumed** during routine inference, allowing 24/7 unlimited availability on free Hugging Face Spaces.

---

## 3. Required Secrets (Hugging Face Settings -> Variables and secrets)

Do **NOT** upload a `.env` file or Firebase service account JSON. Configure these values under the Space **Secrets** tab:

1. `FIREBASE_PROJECT_ID`
   - *Value:* Your Firebase Project ID (e.g. `titanshield-cybercrime-suite`)
2. `FIREBASE_CLIENT_EMAIL`
   - *Value:* Service account email (e.g. `firebase-adminsdk-xyz@titanshield-cybercrime-suite.iam.gserviceaccount.com`)
3. `FIREBASE_PRIVATE_KEY`
   - *Value:* Private key from service account JSON including headers:
     `-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n`

---

## 4. Verification After Deployment

Once the Space status displays **Running**:

1. **Verify Health Endpoint:**
   ```bash
   curl -X GET "https://<USERNAME>-<SPACE_NAME>.hf.space/api/v1/health"
   ```
   Expected response:
   ```json
   {
     "status": "ok",
     "service": "TitanShield API",
     "model_loaded": true,
     "model_version": "1.0.0",
     "feature_count": 30
   }
   ```

2. **Access Interactive Docs:**
   Open browser at: `https://<USERNAME>-<SPACE_NAME>.hf.space/docs`

3. **Verify Gradio Interface:**
   Open browser at: `https://<USERNAME>-<SPACE_NAME>.hf.space/` to view the live diagnostics and test URLs directly.
