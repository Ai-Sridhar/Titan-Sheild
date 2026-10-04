# TitanShield 🛡️
> **"An AI Integrated System for Real-Time Phishing Detection, Digital Safety, and Smart Cybercrime Reporting"**  
> *Tagline: Stay Alert. Stay Secure.*

---

## 📌 Overview

**TitanShield** is a comprehensive, production-grade cybersecurity and cyber defense platform designed to protect users against modern social engineering and credential harvesting attacks. It integrates real-time machine learning URL analysis, background message monitoring, digital evidence preservation, AI-assisted FIR legal draft generation, and end-to-end cybercrime case tracking.

---

## 🚀 Key Features

* **⚡ Real-Time ML Phishing Detection**:
  * Extracts **30 canonical security features** in sub-millisecond time.
  * Powered by a high-accuracy **Gradient Boosting Classifier** (97.4% Accuracy, 0.977 F1 Score).
  * Calibrated 0–100 risk scoring with Low, Medium, High, and Critical risk tiers.
  * Explainable, human-readable indicator breakdown for every analyzed URL.

* **📲 Proactive Message & Link Interception**:
  * Scans incoming SMS and notification links automatically.
  * In-memory URL deduplication cache to prevent redundant scans.
  * Triggers immediate high-priority alert notifications on malicious link detection.

* **🗄️ Tamper-Proof Digital Evidence Vault**:
  * Preserves suspect URLs, timestamps, threat indicators, and analyst notes.
  * Direct one-tap conversion into formal cybercrime complaints.

* **⚖️ AI-Assisted Cybercrime FIR Drafts**:
  * Formulates structured legal First Information Reports (FIRs) automatically.
  * Invocations of **Information Technology Act, 2000 (Section 66D, 66C, 43)** and relevant **Indian Penal Code (IPC / BNS)** provisions.
  * Built-in editor to review, edit, copy, and export drafts ready for police or portal submission.

* **📊 Active Case Tracking Timeline**:
  * Automatically creates and tracks incident lifecycles (`Draft`, `Ready for Submission`, `Under Review`, `Resolved`).

---

## 🏛️ System Architecture

```
                                  +------------------------------------+
                                  |     TitanShield Flutter Client     |
                                  |    (Android Mobile / Desktop)      |
                                  +------------------+-----------------+
                                                     |
             +--------------------+------------------+-------------------+--------------------+
             |                    |                  |                   |                    |
       [Home Dashboard]     [Manual Scan]      [Alerts Feed]      [Evidence & Cases]    [Profile/Config]
             |                    |                  |                   |                    |
             +--------------------+------------------+-------------------+--------------------+
                                                     |
                                                     | HTTP REST / JSON
                                                     v
                                  +------------------------------------+
                                  |       FastAPI Defense Server       |
                                  |       http://0.0.0.0:8000          |
                                  +------------------+-----------------+
                                                     |
                    +--------------------------------+--------------------------------+
                    |                                |                                |
                    v                                v                                v
       [ML Phishing Detection Engine]      [Evidence & Case Store]          [AI FIR Drafting Engine]
       - 30-Feature Canonical Extractor    - Thread-safe JSON Persistence   - IT Act Section 66D & IPC
       - Gradient Boosting Classifier      - URL & Incident Metadata        - Section 66C Identity Theft
       - Risk Scoring & Indicator Signals  - Case Lifecycle State Machine   - Editable Legal FIR Viewer
```

---

## 📁 Project Directory Layout

```
defend_ai/
├── backend/                        # FastAPI REST API Backend
│   ├── main.py                     # App entry point, CORS, lifespan
│   ├── requirements.txt            # Python dependencies
│   ├── test_backend.py             # Integration test suite
│   ├── core/                       # Settings & configurations
│   ├── database/                   # Thread-safe persistent JSON storage
│   ├── schemas/                    # Pydantic data schemas
│   ├── services/                   # Business logic (Scan, Evidence, Complaints, FIR, Cases)
│   ├── api/v1/                     # REST API v1 routes & endpoints
│   └── ml/                         # Machine Learning Pipeline
│       ├── newmodel.pkl            # 30-feature Gradient Boosting model
│       ├── feature_extractor.py    # Sub-millisecond 30-feature extractor
│       ├── predictor.py            # Calibrated inference engine
│       ├── model_metadata.json     # Model metrics & versioning
│       └── model_validator.py      # Batch validation test script
│
├── lib/                            # Flutter Mobile Client
│   ├── main.dart                   # Flutter app entry point
│   ├── core/                       # CyberTheme (Dark Navy/Cyan) & AppConstants
│   ├── models/                     # Data models (Scan, Evidence, Complaint, FIR, Case)
│   ├── services/                   # ApiService, NotificationService, SmsService, AuthService
│   ├── widgets/                    # CyberCard, NeonButton, RiskBadge, ServerStatusBanner
│   └── screens/                    # UI Screens (Dashboard, Scan, Alerts, Evidence, FIR, Cases)
│
└── Url/                            # Original ML Dataset & Virtual Environment
    ├── venv/                       # Pre-configured Python virtual environment
    └── DataFiles/                  # UCI Phishing benchmark dataset
```

---

## ⚡ How to Run TitanShield

### 1. Start the FastAPI Backend

Open a terminal at the project root (`c:\Applications\defend_ai`) and run:

```powershell
# Option A: Run using the bundled virtual environment Python (Recommended)
.\Url\venv\Scripts\python.exe -m uvicorn backend.main:app --host 0.0.0.0 --port 8000 --reload

# Option B: Run main.py directly with venv
.\Url\venv\Scripts\python.exe backend\main.py
```

* **API Root:** `http://localhost:8000`
* **Swagger Interactive Docs:** `http://localhost:8000/docs`
* **Health Check:** `http://localhost:8000/api/v1/health`

---

### 2. Run the Flutter Application

#### Running on Windows Desktop:
```powershell
flutter run -d windows
```

#### Running on a Physical Android Phone (Connected via USB):
1. Enable **USB Debugging** on your phone.
2. Enable port forwarding so your phone can reach your computer's FastAPI server:
   ```powershell
   adb reverse tcp:8000 tcp:8000
   ```
3. Run the app:
   ```powershell
   flutter run -d <your-device-id>
   # Example: flutter run -d 10BE2H1ZYL000ZF
   ```
4. *(Alternative)* If connecting over Wi-Fi, open the TitanShield App -> go to **Profile** -> **Backend Server Endpoint** -> enter your computer's local IP (e.g. `http://192.168.1.15:8000`).

#### Running on Android Emulator:
```powershell
flutter run
```
*(The app automatically connects to `http://10.0.2.2:8000` inside the Android Emulator).*

---

## 🧪 Testing & Verification

### 1. Test ML Pipeline (12 Test Cases):
```powershell
.\Url\venv\Scripts\python.exe backend\ml\model_validator.py
```
> Output: `12 / 12 tests passed (100.0%)`

### 2. Test Backend API Endpoints (6 Test Suites):
```powershell
.\Url\venv\Scripts\python.exe backend\test_backend.py
```
> Output: `ALL 6 BACKEND INTEGRATION TESTS PASSED PERFECTLY!`

### 3. Test Flutter Client:
```powershell
flutter test
```
> Output: `All tests passed!`

### 4. Build Android Debug APK:
```powershell
flutter build apk --debug
```
> Output: `√ Built build\app\outputs\flutter-apk\app-debug.apk`

---

## 🎯 Demonstration Scenarios

| Scenario | Target URL | Expected Detection | Risk Score | Recommended Action |
|---|---|---|---|---|
| **Safe Website** | `https://www.google.com` | **SAFE LINK** | `0 / 100` (Low) | Safe to browse |
| **Safe Portal** | `https://cybercrime.gov.in` | **SAFE LINK** | `0 / 100` (Low) | Safe to browse |
| **Brand Impersonation** | `https://microsoft.com.evil-site.xyz/login` | **PHISHING DETECTED** | `100 / 100` (Critical) | Save Evidence / Report |
| **Aadhar KYC Scam** | `http://update-aadhar-kyc.top/verify.php` | **PHISHING DETECTED** | `100 / 100` (Critical) | Save Evidence / Generate FIR |
| **IP-based Phish** | `http://192.168.1.1/login.php?user=admin` | **PHISHING DETECTED** | `100 / 100` (Critical) | Save Evidence / Report |

---

## 🛠️ REST API Reference

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/api/v1/health` | Service health status & ML model version |
| `POST` | `/api/v1/scan` | Analyze a URL and return risk prediction & confidence |
| `POST` | `/api/v1/scan/batch` | Analyze multiple URLs in a single request |
| `GET` | `/api/v1/scans` | Retrieve recent scan history |
| `POST` | `/api/v1/evidence` | Save a digital evidence record to vault |
| `GET` | `/api/v1/evidence` | List all saved digital evidence records |
| `DELETE` | `/api/v1/evidence/{id}` | Remove an evidence record |
| `POST` | `/api/v1/complaints` | File a cybercrime complaint & create tracking case |
| `GET` | `/api/v1/complaints` | List all filed complaints |
| `POST` | `/api/v1/complaints/{id}/fir-draft` | Generate AI-assisted legal FIR draft |
| `GET` | `/api/v1/cases` | List all active cybercrime cases and statuses |
| `PUT` | `/api/v1/cases/{id}/status` | Update incident case status |

---

## 💡 Troubleshooting

* **`ModuleNotFoundError: No module named 'fastapi'`**:
  * Ensure you execute Python from the pre-configured virtual environment: `.\Url\venv\Scripts\python.exe -m uvicorn backend.main:app --host 0.0.0.0 --port 8000 --reload` rather than the system global Python.
* **`[ApiService] Scan error: TimeoutException` on Physical Phone**:
  * Run `adb -s <device-id> reverse tcp:8000 tcp:8000` (e.g. `adb -s 10BE2H1ZYL000ZF reverse tcp:8000 tcp:8000`) so that network calls from your phone on port 8000 are forwarded directly through USB to your computer.
* **`adb.exe: more than one device/emulator`**:
  * If an offline emulator is listed in `adb devices`, specify your phone's ID with the `-s` flag:
    ```powershell
    adb -s 10BE2H1ZYL000ZF reverse tcp:8000 tcp:8000
    ```
  * Or reset the ADB server: `adb kill-server` and then `adb devices`.

---

## 📜 License & Academic Attribution
* Developed as Mini Project: **"An AI Integrated System for Real-Time Phishing Detection, Digital Safety, and Smart Cybercrime Reporting"**.
* Built using FastAPI, Scikit-Learn, Flutter, and Material 3 Cyber Theme.
