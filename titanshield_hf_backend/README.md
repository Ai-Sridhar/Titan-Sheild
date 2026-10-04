---
title: TitanShield API
emoji: 🛡️
colorFrom: blue
colorTo: indigo
sdk: gradio
sdk_version: 4.44.1
app_file: app.py
pinned: false
python_version: "3.10.13"
---

# 🛡️ TitanShield Production Backend

**AI-Integrated System for Real-Time Phishing Detection, Digital Safety, and Smart Cybercrime Reporting**

Self-contained production backend package designed specifically for zero-cost deployment on **Hugging Face Spaces (Gradio SDK / ZeroGPU / CPU)**, with high-performance REST API services for the TitanShield Flutter client application.

---

## 1. Overview & Purpose

TitanShield provides a multi-layered cybersecurity defense suite:
1. **Real-Time Phishing URL Detection:** Runs an authentic Scikit-Learn `GradientBoostingClassifier` trained on the benchmark UCI dataset (11,054 samples) with **97.4% accuracy**.
2. **30 Canonical Feature Extractor:** Pure-Python lexical, structural, host, and entropy feature engineering pipeline executing in sub-50ms without external network latency.
3. **Forensic Evidence Vault:** Cryptographically isolated evidence collection stored in Google Cloud Firestore.
4. **Smart Cybercrime Complaints & Cases:** Structured complaint tracking and incident case tracking.
5. **AI-Assisted FIR Draft Generator:** Synthesizes technical indicators, incident facts, and legal statutes (IT Act 2000 §66D/66C, IPC §419/420) into formal complaint documents for law enforcement submission.

---

## 2. Architectural Design

```
Flutter Mobile / Web App
        │
        ▼ (HTTPS + Bearer <Firebase_ID_Token>)
Hugging Face Space (PORT 7860)
        │
        ├── Gradio Runtime (Hugging Face Interface Layer & Diagnostics)
        │
        └── FastAPI Engine (Core REST API: /api/v1/*, /docs, /openapi.json)
                │
                ├── FirebaseTokenVerifier (Verifies JWT via Firebase Admin SDK)
                │       └── Derives authoritative Firebase UID
                │
                ├── ML Subsystem (Pure CPU Deterministic Inference)
                │       ├── URLFeatureExtractor (Extracts 30 canonical features)
                │       └── PhishingPredictor (GradientBoostingClassifier)
                │
                └── Persistence Engine (Google Cloud Firestore)
                        └── Multi-tenant UID Scoping: users/{uid}/*
```

---

## 3. Directory Structure

```
titanshield_hf_backend/
├── app.py                           # Application entrypoint (Gradio + FastAPI mount)
├── requirements.txt                 # Pinned, tested dependencies (CPU & ZeroGPU ready)
├── README.md                        # Primary architecture and operation guide
├── DEPLOYMENT.md                    # Hugging Face deployment specification
├── API_CONTRACT.md                  # Complete REST API specification for Flutter
├── MANUAL_HUGGINGFACE_UPLOAD.md     # Step-by-step Hugging Face web UI upload guide
├── .env.example                     # Environment configuration template
├── .gitignore                       # Git/space exclusion rules
│
├── model/
│   ├── phishing_model.pkl           # Real trained GradientBoostingClassifier (250 KB)
│   ├── feature_schema.json          # Canonical 30-feature schema definition
│   └── model_metadata.json          # Model version, metrics, and training provenance
│
├── app/
│   ├── __init__.py
│   ├── main.py                      # FastAPI app initialization, CORS, and error handlers
│   │
│   ├── api/
│   │   ├── __init__.py
│   │   └── v1/
│   │       ├── __init__.py
│   │       ├── router.py            # Master API router
│   │       └── endpoints/
│   │           ├── __init__.py
│   │           ├── health.py        # GET /api/v1/health
│   │           ├── scan.py          # POST /api/v1/scan, /scans, /debug
│   │           ├── evidence.py      # POST, GET, DELETE /api/v1/evidence
│   │           ├── complaints.py    # POST, GET, PUT /api/v1/complaints
│   │           └── cases.py         # GET, PUT /api/v1/cases
│   │
│   ├── core/
│   │   ├── __init__.py
│   │   ├── config.py                # Relative path configuration and env settings
│   │   └── security.py              # Firebase Admin token verification & auth dependencies
│   │
│   ├── database/
│   │   ├── __init__.py
│   │   └── firestore.py             # Firestore client with strict UID multi-tenant isolation
│   │
│   ├── ml/
│   │   ├── __init__.py
│   │   ├── feature_extractor.py     # Real 30-feature extraction engine
│   │   ├── predictor.py             # Model inference, risk score, and telemetry
│   │   └── model_validator.py       # Fail-fast model and schema integrity checker
│   │
│   ├── schemas/
│   │   ├── __init__.py
│   │   ├── health.py
│   │   ├── scan.py
│   │   ├── evidence.py
│   │   ├── complaints.py
│   │   ├── case.py
│   │   └── fir.py
│   │
│   └── services/
│       ├── __init__.py
│       ├── scan_service.py
│       ├── evidence_service.py
│       ├── complaint_service.py
│       ├── case_service.py
│       └── fir_service.py
│
└── tests/
    ├── __init__.py
    ├── test_health.py               # Health and API info verification
    ├── test_model.py                # Model file, schema integrity, and inference tests
    ├── test_features.py             # 30-feature extraction and determinism tests
    ├── test_scan.py                 # Scan auth enforcement and payload validation tests
    └── test_security.py             # Multi-tenant user UID isolation & rejection tests
```

---

## 4. Machine Learning Pipeline

### Model Details
- **Algorithm:** Scikit-Learn `GradientBoostingClassifier`
- **Trained Artifact:** `model/phishing_model.pkl` (250,649 bytes)
- **Input Shape:** `(1, 30)` feature vector
- **Classes:** `[-1, 1]` where `-1` represents Phishing/Malicious and `1` represents Safe/Legitimate
- **Inference Runtime:** Pure CPU (Deterministic, ~1-2 ms latency, 0 GPU quota consumed)

### 30 Canonical Features
The feature schema is strictly loaded from `model/feature_schema.json`:
1. `UsingIP`
2. `LongURL`
3. `ShortURL`
4. `Symbol@`
5. `Redirecting//`
6. `PrefixSuffix-`
7. `SubDomains`
8. `HTTPS`
9. `DomainRegLen`
10. `Favicon`
11. `NonStdPort`
12. `HTTPSDomainURL`
13. `RequestURL`
14. `AnchorURL`
15. `LinksInScriptTags`
16. `ServerFormHandler`
17. `InfoEmail`
18. `AbnormalURL`
19. `WebsiteForwarding`
20. `StatusBarCust`
21. `DisableRightClick`
22. `UsingPopupWindow`
23. `IframeRedirection`
24. `AgeofDomain`
25. `DNSRecording`
26. `WebsiteTraffic`
27. `PageRank`
28. `GoogleIndex`
29. `LinksPointingToPage`
30. `StatsReport`

---

## 5. Security & Multi-Tenant User Isolation

### Firebase ID Token Enforcement
All user operations require an HTTP Bearer header containing a valid Firebase ID Token. The backend:
1. Rejects missing, malformed, or expired tokens with `401 Unauthorized`.
2. Verifies cryptographic signatures against Google Firebase Public Keys using Firebase Admin SDK.
3. Derives the authoritative `uid` directly from the validated token.
4. **Never** trusts any client-submitted `user_id` parameter.

### Strict Multi-Tenant Data Isolation
Every Firestore query and storage path is partitioned by the authenticated UID:
- `users/{uid}/scans/{scanId}`
- `users/{uid}/evidence/{evidenceId}`
- `users/{uid}/complaints/{complaintId}`
- `users/{uid}/cases/{caseId}`
- `users/{uid}/fir_drafts/{firId}`

If User A attempts to view, edit, or delete an object belonging to User B, the request is rejected with `404 Not Found` (resource inaccessible).

---

## 6. Zero Demo / Mock Policy

This backend is built strictly for production:
- **No mock token bypasses:** Fake tokens are strictly rejected.
- **No URL allowlists:** The real Gradient Boosting Classifier runs on every URL.
- **No hardcoded users:** All user identity derives from verified Firebase JWT tokens.
- **No fake FIR filing:** Clearly marked as AI-assisted draft preparation for user submission.
- **No temporary local JSON storage for user data:** Uses Google Cloud Firestore for all user records.

---

## 7. Environment Variables & Hugging Face Secrets

Configure the following environment variables in your local `.env` or in Hugging Face Space **Settings -> Secrets**:

| Variable | Description |
|:---|:---|
| `FIREBASE_PROJECT_ID` | Firebase project identifier |
| `FIREBASE_CLIENT_EMAIL` | Firebase Service Account email address |
| `FIREBASE_PRIVATE_KEY` | Firebase Service Account private key (`-----BEGIN PRIVATE KEY...`) |

*Never upload `.env` or service account JSON files to git or Hugging Face Space files.*

---

## 8. Local Execution & Testing

### Run Automated Tests
```bash
python -m unittest discover -s tests
```
All 21 unit and integration tests run in under 2 seconds.

### Start Local Server
```bash
python app.py
```
Server runs at `http://localhost:7860`. Test health status at `http://localhost:7860/api/v1/health`.
