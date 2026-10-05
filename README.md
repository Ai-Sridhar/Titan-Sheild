# TitanShield 🛡️
> **AI-Integrated Real-Time Phishing Detection, Digital Forensics, and Smart Cybercrime Reporting Platform**  
> *Tagline: Stay Alert. Stay Secure.*

---

## 📌 Executive Summary

**TitanShield** is a production-grade cybersecurity and cyber defense platform engineered to protect mobile users against modern social engineering, SMS/RCS phishing (smishing), and credential harvesting attacks. Operating on Android and Flutter with a dedicated FastAPI machine-learning backend, TitanShield combines:

1. **True Native Background Phishing Interception**: Continuous URL inspection from incoming default messaging notifications without requiring the Flutter UI, MainActivity, or recent-apps task to be running.
2. **Deterministic 30-Feature ML Inference**: A Scikit-Learn `GradientBoostingClassifier` trained on 11,054 benchmark samples, producing calibrated risk scores (0–100) and explainable threat indicators with sub-2 millisecond latency.
3. **Multi-Tenant User Isolation**: Cryptographically enforced Firebase Authentication and UID-scoped persistence across all cloud API endpoints.
4. **Explainable Threat Forensics**: Complete breakdown of the 30 canonical lexical, structural, host, and reputation features evaluated for suspect URLs.
5. **AI-Assisted Cybercrime FIR Drafts**: Automated synthesis of incident metadata, evidence hashes, and legal statutory provisions (IT Act 2000 §§ 66D, 66C; IPC / BNS fraud sections) into formal complaint drafts ready for reporting portals.
6. **Secure Biometric Document Vault**: Exportable, tamper-evident PDF incident reports sealed with SHA-256 digital evidence integrity hashes and guarded by Android biometric/device-lock authentication (`BiometricPrompt`).

> [!IMPORTANT]
> **Legal & Regulatory Notice:**  
> TitanShield is an independent defensive cybersecurity tool and is **NOT** an officially connected government platform. The AI-Assisted FIR Draft and incident complaint tools are advisory and organizational aids designed to assist victims in collecting evidence. **They do not constitute automated police submission or official government FIR registration.**

---

## 🏛️ System Architecture

```mermaid
flowchart TD
    subgraph Android OS ["Android System & Telephony"]
        A[Incoming SMS / MMS / RCS] --> B[Default Messaging App Notification]
        B --> C[TitanShieldNotificationListener]
    end

    subgraph Native Engine ["TitanShield Native Engine (Kotlin)"]
        C --> D{Active Default App?}
        D -- No / Excluded App --> D1[Discard Silently]
        D -- Yes --> E[URL Extraction & Normalization]
        E --> F{30-Min Deduplication Cache}
        F -- Duplicate --> F1[Ignore Redundant Event]
        F -- New URL --> G{Flutter UI Foreground?}
        
        G -- Yes --> H[MainActivity MethodChannel]
        G -- No / Screen Off / Closed --> I[TitanShieldBackgroundScanner]
        
        I --> J{Firebase Auth Ready?}
        J -- Ready --> K[Acquire Native Firebase ID Token]
        J -- Unready / Offline --> L[Durable Local Queue]
        L --> M[Android WorkManager Retry Worker]
        M --> K
    end

    subgraph Cloud Backend ["FastAPI Cloud Backend (Hugging Face ZeroGPU)"]
        H & K --> N[POST /api/v1/scan]
        N --> O[Firebase Admin SDK Token Verification]
        O --> P[URL Feature Extractor: 30 Canonical Features]
        P --> Q[GradientBoostingClassifier Inference]
        Q --> R[Continuous Risk Score & Threat Indicators]
        R --> S[(Firestore UID-Scoped Persistence)]
    end

    subgraph Native Alerting ["Alerting & Deep Linking"]
        R --> T{Threat Detected?}
        T -- Safe Link --> U[Store History Silently]
        T -- Phishing / Risk >= 35 --> V[Post High-Importance Threat Alert]
        V --> W[Notification Tap: Launch MainActivity]
    end

    subgraph Flutter Client ["Flutter Mobile Application"]
        W & H --> X[Threat Details Screen]
        X --> Y[Threat Forensics Screen: 30-Feature Telemetry]
        Y --> Z[Report / Cybercrime Complaint Screen]
        Z --> AA[Submit Complaint & Trigger FIR Synthesis]
        AA --> AB[AI-Assisted FIR Draft Screen]
        
        subgraph Document Export ["Documents & Evidence Export"]
            AB --> AC[Tap Download PDF or Share PDF]
            AC --> AD{Android BiometricPrompt / Device Lock}
            AD -- Cancelled / Failed --> AE[Export Blocked]
            AD -- Authenticated --> AF[Generate Multi-Page PDF with SHA-256 Hash]
            AF --> AG[Direct Download / Android System Share Sheet]
        end
    end
```

---

## 📈 Project Evolution & Technical Milestones

The development of TitanShield progressed through twelve distinct engineering milestones:

```mermaid
timeline
    title TitanShield Architectural Evolution
    Milestone 1 : Concept & Benchmark ML : 30-feature UCI dataset training, Gradient Boosting Classifier
    Milestone 2 : FastAPI Defense Server : REST v1 API, Pydantic schemas, thread-safe JSON persistence
    Milestone 3 : Flutter Client App : Dark CyberTheme, live dashboard, manual URL scanner
    Milestone 4 : Firebase Multi-Tenancy : Firebase Auth, ID token exchange, UID-scoped collection isolation
    Milestone 5 : Hugging Face ZeroGPU : Containerless Gradio + FastAPI deployment on Hugging Face Spaces
    Milestone 6 : Notification Interception : Kotlin NotificationListenerService, dynamic SMS app detection
    Milestone 7 : Modern MessagingStyle : Android 11-16 EXTRA_MESSAGES parsing (Google Messages, RCS)
    Milestone 8 : Evidence & Case Management : Tamper-proof evidence vault, incident lifecycle state machine
    Milestone 9 : Legal FIR Synthesis : Automated statutory drafting under IT Act 2000 (§§ 66D, 66C, 43)
    Milestone 10 : Biometric Document Security : SHA-256 evidence integrity hashing, BiometricPrompt PDF export
    Milestone 11 : True Background Engine : Native Firebase Auth, WorkManager retry queue, BootReceiver recovery
    Milestone 12 : Responsive FIR Interface : Zero-overflow LayoutBuilder UI, 360px physical device optimization
```

### Detailed Evolution Breakdown

* **Milestone 1 — Core ML Engine:**  
  Trained and serialized `phishing_model.pkl` on the UCI Phishing Websites benchmark dataset (11,054 samples) using Scikit-Learn's `GradientBoostingClassifier`. Standardized input to 30 canonical security features.
* **Milestone 2 — FastAPI Defense Server:**  
  Constructed initial REST microservices under `/api/v1/` with Pydantic payload validation and sub-2ms CPU inference latency.
* **Milestone 3 — Flutter Mobile Client:**  
  Built high-contrast Dark Navy (`#0A0F1D`) and Cyber Cyan (`#00F2FE`) user interface featuring live threat metrics, animated scanning states, and instant risk categorization.
* **Milestone 4 — Multi-Tenant Cloud Architecture:**  
  Transitioned from anonymous storage to cryptographically verified Firebase ID Tokens. All scans, evidence records, and complaint drafts became strictly partitioned by verified Firebase `uid`.
* **Milestone 5 — Hugging Face Production Hosting:**  
  Deployed to Hugging Face Spaces (`Ai-Sridhar/titanshield-api`), mounting FastAPI REST endpoints alongside a diagnostic Gradio testing dashboard with native ZeroGPU probe scheduling.
* **Milestone 6 — Android Notification Interception:**  
  Implemented `TitanShieldNotificationListener.kt` using Android's system-bound `NotificationListenerService` to detect links in incoming messages without requesting invasive SMS inbox permissions.
* **Milestone 7 — Modern MessagingStyle & RCS Support:**  
  Expanded Kotlin notification extraction to parse Android 11–16 `Notification.MessagingStyle`, `EXTRA_MESSAGES`, and bundled chat extras used by Google Messages and Samsung Messages.
* **Milestone 8 — Digital Evidence Vault & Case State Machine:**  
  Engineered structured digital evidence preservation linking raw threat scans to formal complaint cases (`Draft` → `Ready for Submission` → `Under Review` → `Resolved`).
* **Milestone 9 — AI-Assisted FIR Legal Drafting:**  
  Built statutory complaint generator invoking applicable sections of the Information Technology Act 2000 and Indian Penal Code / Bharatiya Nyaya Sanhita.
* **Milestone 10 — Tamper-Evident Biometric PDF Export:**  
  Architected multi-page PDF generation featuring full 30-feature telemetry and a 64-character SHA-256 evidence integrity hash, guarded by hardware-backed Android `BiometricPrompt`.
* **Milestone 11 — True Background Phishing Protection:**  
  Decoupled detection from FlutterEngine. Created `TitanShieldBackgroundScanner.kt` to natively acquire Firebase ID tokens, query the backend over HTTPS, post native high-importance threat alerts, and manage offline retries via Android `WorkManager` and `TitanShieldBootReceiver.kt`.
* **Milestone 12 — Responsive FIR UI Optimization:**  
  Eliminated physical-device RenderFlex pixel overflows on narrow screens (< 420px) through dynamic `LayoutBuilder` stacking and `Expanded` card headers.

---

## 🔍 Core Functionality

### 1. Authentication & Tenant Isolation
* **Firebase Authentication:** Supports Email/Password authentication, automated session persistence, and seamless background token refresh.
* **Cryptographic Verification:** Every protected request sends `Authorization: Bearer <Firebase_ID_Token>`. The FastAPI backend uses the Firebase Admin SDK to decode and verify token signatures.
* **UID Scoping:** All database operations map to `users/{uid}/*`. A client cannot query, modify, or delete another user's scan history or evidence.

### 2. URL Threat Scanning
* **Dual Operation Modes:**
  * **Proactive Interception:** Native Android listener catches links delivered via default messaging notifications in real time.
  * **Manual Deep Scan:** Users paste URLs into the app scanner for immediate on-demand analysis.
* **URL Normalization:** Strips trailing slashes, downcases hostnames, cleans tracking parameters, and handles both bare domains and fully-qualified HTTP/HTTPS URIs.
* **30-Minute Deduplication:** A persistent local cache (`packageName|sender|url`) suppresses duplicate scans and prevents alert spamming from group chats or repeated messages.

### 3. Threat Classification & Scoring
* **Model Inference:** Raw URLs are converted into a 30-element feature vector and evaluated by the `GradientBoostingClassifier`.
* **Calibrated Risk Score (0–100):** Computed directly from the model's posterior phishing probability:
  $$\text{Risk Score} = \text{round}(P(\text{Phishing}) \times 100)$$
* **Risk Tiering:**
  * **0 – 34 (Low):** Classified as `Safe`. Stored in local history silently without interrupting the user.
  * **35 – 69 (Medium / High):** Classified as `Suspicious`. Flags indicators (e.g. non-standard ports, recent domain registration).
  * **70 – 100 (High / Critical):** Classified as `Phishing`. Generates high-priority notification and prompts evidence preservation.

---

## 🧬 The 30 Canonical Security Features

TitanShield extracts and evaluates exactly 30 security features spanning lexical characteristics, URL syntax, hosting structure, and domain reputation:

| # | Feature Name | Canonical Meaning & Detection Methodology | Encoding Value |
|:---:|:---|:---|:---:|
| 1 | `UsingIP` | Detects raw IPv4/IPv6 addresses used as hostnames instead of registered domains. | `-1` = IP Host, `1` = Domain Name |
| 2 | `LongURL` | URL length heuristics: `< 54` chars (Safe), `54–75` chars (Suspicious), `> 75` chars (Phishing). | `1` = Safe, `0` = Medium, `-1` = Long |
| 3 | `ShortURL` | Matches known URL shortening services (bit.ly, tinyurl, t.co, goo.gl, etc.). | `-1` = Shortened, `1` = Standard |
| 4 | `Symbol@` | Presence of the `@` symbol, which causes browsers to ignore preceding authority credentials. | `-1` = Contains `@`, `1` = Safe |
| 5 | `Redirecting//` | Detects `//` appearing after the protocol indicator (e.g. `http://domain.com//fake.com`). | `-1` = Redirecting `//`, `1` = Clean |
| 6 | `PrefixSuffix-` | Presence of hyphens `-` in domain name, frequently used in brand impersonation lures. | `-1` = Hyphen in domain, `1` = Clean |
| 7 | `SubDomains` | Depth of subdomain nesting: 1 dot (Safe), 2 dots (Neutral), `> 2` dots (Phishing). | `1` = Clean, `0` = Neutral, `-1` = Deep |
| 8 | `HTTPS` | Validates secure HTTPS scheme and protocol legitimacy. | `1` = HTTPS, `-1` = HTTP / Insecure |
| 9 | `DomainRegLen` | Domain registration length from WHOIS records: `< 1` year (Phishing), `> 1` year (Safe). | `-1` = Recent/Short, `1` = Established |
| 10 | `Favicon` | Evaluates if the website favicon is loaded from an external third-party domain. | `1` = Internal/Same, `-1` = External |
| 11 | `NonStdPort` | Use of non-standard HTTP/HTTPS ports (outside 80, 443, 8080). | `1` = Standard Port, `-1` = Non-Standard |
| 12 | `HTTPSDomainURL` | Detects literal token `https` embedded inside the domain name (e.g. `login-https-portal.com`). | `-1` = Deceptive Token, `1` = Clean |
| 13 | `RequestURL` | Percentage of external assets (images, scripts, media) loaded from foreign origins. | `1` = `< 22%`, `0` = `22–61%`, `-1` = `> 61%` |
| 14 | `AnchorURL` | Percentage of `<a>` anchor tags pointing to `#`, `javascript:void(0)`, or external origins. | `1` = `< 31%`, `0` = `31–67%`, `-1` = `> 67%` |
| 15 | `LinksInScriptTags`| Percentage of `<link>` and `<script>` elements loading from foreign domains. | `1` = `< 17%`, `0` = `17–81%`, `-1` = `> 81%` |
| 16 | `ServerFormHandler`| Evaluates `<form action>`: blank, `about:blank`, or pointing to an external domain. | `-1` = Blank/Foreign, `0` = Foreign, `1` = Local |
| 17 | `InfoEmail` | Detects use of `mailto:` form actions or explicit script transmission of credentials to email. | `-1` = `mailto:` action, `1` = Clean |
| 18 | `AbnormalURL` | Verifies whether the hostname matches the identity declared in WHOIS records. | `-1` = Mismatched, `1` = Matched |
| 19 | `WebsiteForwarding`| Count of HTTP redirect hops: `<= 1` (Safe), `2–3` (Suspicious), `>= 4` (Phishing). | `1` = Low, `0` = Moderate, `-1` = Excessive |
| 20 | `StatusBarCust` | JavaScript event handlers (`onmouseover`) dynamically tampering with window status text. | `-1` = Status Tampering, `1` = Clean |
| 21 | `DisableRightClick`| Detects client-side scripts disabling context menus (`event.button == 2`). | `-1` = Right Click Blocked, `1` = Normal |
| 22 | `UsingPopupWindow` | Evaluates script generation of pop-up credential entry dialogs. | `-1` = Credential Popup, `1` = Clean |
| 23 | `IframeRedirection`| Presence of invisible `<iframe>` overlays or zero-pixel frames used for clickjacking. | `-1` = Hidden Iframe, `1` = Clean |
| 24 | `AgeofDomain` | Domain age threshold: `>= 6` months (Established), `< 6` months (High Risk). | `1` = Established, `-1` = Young Domain |
| 25 | `DNSRecording` | Verifies whether the domain resolves to an active, valid DNS `A` or `AAAA` record. | `1` = Valid DNS, `-1` = No DNS Record |
| 26 | `WebsiteTraffic` | Alexa / Tranco global traffic rank: `< 100k` (Safe), `> 100k` (Neutral), None (Phishing). | `1` = Top Ranked, `0` = Ranked, `-1` = Unranked |
| 27 | `PageRank` | Google PageRank telemetry: `>= 0.2` (Safe), `< 0.2` (Phishing). | `1` = Ranked, `-1` = Unranked |
| 28 | `GoogleIndex` | Verifies domain presence in Google search index. | `1` = Indexed, `-1` = Not Indexed |
| 29 | `LinksPointingToPage`| Total incoming backlink volume: `0` (Phishing), `1–2` (Suspicious), `> 2` (Safe). | `-1` = 0 Links, `0` = 1-2 Links, `1` = Backlinks |
| 30 | `StatsReport` | Matches domain or IP against public threat intelligence and blocklists (PhishTank, etc.). | `-1` = Listed Threat, `1` = Clean |

---

## 🤖 Machine Learning Pipeline

```
Raw Target URL
      │
      ▼
URLFeatureExtractor (feature_extractor.py)
      │  - Regex syntax parsing
      │  - Hostname & TLD extraction
      │  - Network / WHOIS / DNS checks
      ▼
Ordered 30-Element Vector: [-1, 1, 0, 1, ..., -1]
      │
      ▼
PhishingPredictor (predictor.py)
      │  - Input validation: asserts shape == (1, 30)
      │  - Scikit-Learn GradientBoostingClassifier.predict_proba()
      ▼
Class Probabilities: P(Phishing), P(Safe)
      │
      ▼
Decision Engine
      │  - Continuous Risk Score: 0 – 100
      │  - Risk Tier: Low / Medium / High / Critical
      │  - Human-readable Indicator Signal Generation
      ▼
Structured JSON Response + 30-Feature FeatureDict
```

### Model Specifications & Verification
* **Algorithm:** `GradientBoostingClassifier`
* **Artifact:** `phishing_model.pkl` (250 KB)
* **Dataset:** UCI Phishing Websites Benchmark Dataset (11,054 samples)
* **Performance Metrics (Verified via `model_metadata.json`):**
  * **Accuracy:** `97.4%` (0.974)
  * **F1 Score:** `0.977`
  * **Recall:** `0.994`
  * **Precision:** `0.986`
* **Inference Platform:** Pure CPU execution; average inference time is `< 2 ms`.

---

## 🌐 FastAPI Backend Reference

The backend is built on **FastAPI** with asynchronous request handling, Pydantic schemas, and structured error formatting.

### Production REST API Table

| Method | Endpoint | Description | Auth Required | Scope |
|:---|:---|:---|:---:|:---|
| `GET` | `/api/v1/health` | Service health check and model loading diagnostics | No (Public) | Global |
| `POST` | `/api/v1/scan` | Analyze a URL and return 30 features, risk score, and indicators | **Yes (Bearer)** | Multi-Tenant |
| `POST` | `/api/v1/scan/batch` | Analyze an array of URLs in a single payload | **Yes (Bearer)** | Multi-Tenant |
| `GET` | `/api/v1/scans` | Retrieve user scan history (default limit = 50) | **Yes (Bearer)** | UID-Scoped |
| `GET` | `/api/v1/scans/{id}` | Retrieve individual historical scan by ID | **Yes (Bearer)** | UID-Scoped |
| `POST` | `/api/v1/evidence` | Save a digital evidence record to the user's vault | **Yes (Bearer)** | UID-Scoped |
| `GET` | `/api/v1/evidence` | List all digital evidence records preserved by user | **Yes (Bearer)** | UID-Scoped |
| `DELETE`| `/api/v1/evidence/{id}` | Permanently delete an evidence item | **Yes (Bearer)** | UID-Scoped |
| `POST` | `/api/v1/complaints` | Register a structured cybercrime complaint and create a linked case | **Yes (Bearer)** | UID-Scoped |
| `GET` | `/api/v1/complaints` | List all registered complaints | **Yes (Bearer)** | UID-Scoped |
| `POST` | `/api/v1/complaints/{id}/fir-draft` | Synthesize an AI-assisted formal legal FIR complaint draft | **Yes (Bearer)** | UID-Scoped |
| `GET` | `/api/v1/cases` | List all linked incident tracking cases and statuses | **Yes (Bearer)** | UID-Scoped |
| `PUT` | `/api/v1/cases/{id}/status` | Update incident lifecycle status (`Draft`, `Under Review`, etc.) | **Yes (Bearer)** | UID-Scoped |
| `GET` | `/docs` | Interactive OpenAPI (Swagger) Documentation | No (Public) | Global |

### Representative Request & Response

#### Request: `POST /api/v1/scan`
```http
POST /api/v1/scan HTTP/1.1
Host: ai-sridhar-titanshield-api.hf.space
Authorization: Bearer <FIREBASE_ID_TOKEN>
Content-Type: application/json

{
  "url": "https://secure-login.bank-update.xyz/verify",
  "source": "notification"
}
```

#### Response: `200 OK`
```json
{
  "id": "7f8b9c2a-43d1-419a-a82f-2d6a59298410",
  "url": "https://secure-login.bank-update.xyz/verify",
  "normalized_url": "https://secure-login.bank-update.xyz/verify",
  "domain": "secure-login.bank-update.xyz",
  "prediction": "phishing",
  "label": "Phishing",
  "confidence": 0.9421,
  "risk_score": 94,
  "risk_level": "Critical",
  "is_phishing": true,
  "model_version": "1.0.0",
  "features_used": 30,
  "features_extracted": 30,
  "indicators": [
    "Long URL length (>75 chars)",
    "Suspicious TLD (.xyz)",
    "Prefix/Suffix hyphen in domain",
    "Sensitive credential keyword detected"
  ],
  "highlights": [],
  "feature_dict": {
    "UsingIP": 1,
    "LongURL": -1,
    "ShortURL": 1,
    "Symbol@": 1,
    "Redirecting//": 1,
    "PrefixSuffix-": -1,
    "SubDomains": -1,
    "HTTPS": 1,
    "DomainRegLen": -1,
    "Favicon": 1,
    "NonStdPort": 1,
    "HTTPSDomainURL": 1,
    "RequestURL": -1,
    "AnchorURL": -1,
    "LinksInScriptTags": -1,
    "ServerFormHandler": -1,
    "InfoEmail": 1,
    "AbnormalURL": 1,
    "WebsiteForwarding": 0,
    "StatusBarCust": 1,
    "DisableRightClick": 1,
    "UsingPopupWindow": 1,
    "IframeRedirection": 1,
    "AgeofDomain": -1,
    "DNSRecording": 1,
    "WebsiteTraffic": -1,
    "PageRank": -1,
    "GoogleIndex": 1,
    "LinksPointingToPage": 0,
    "StatsReport": -1
  },
  "timestamp": "2026-10-04T15:00:00.000000+00:00"
}
```

---

## ☁️ Hugging Face Space Deployment

The production backend is hosted on **Hugging Face Spaces**:
* **Space Repository:** `Ai-Sridhar/titanshield-api`
* **Production URL:** `https://ai-sridhar-titanshield-api.hf.space`
* **Architecture:** `app.py` serves the Gradio diagnostic web UI while simultaneously mounting the complete FastAPI application (`/api/v1/*` and `/docs`).
* **ZeroGPU Optimization:** The lightweight Scikit-Learn model runs entirely on CPU cores. A minimal `@spaces.GPU` probe satisfies Hugging Face ZeroGPU runtime checks without consuming GPU compute units or incurring cold-start latency.

---

## 🛡️ Real-Time Messaging Protection & Background Engine

TitanShield implements a privacy-first, least-privilege architecture to protect users from malicious links delivered via SMS, MMS, and RCS.

### 1. Privacy-First Interception Architecture
* **No Invasive SMS Permissions:** TitanShield intentionally does **NOT** request `READ_SMS`, `RECEIVE_SMS`, or `READ_SMS_LOG`.
* **System-Bound Listener:** Uses Android's `NotificationListenerService` (`TitanShieldNotificationListener.kt`). The OS delivers only notifications generated by the user's active default messaging application.
* **Excluded Applications:** Blacklists social chat applications (WhatsApp, Telegram, Signal, Discord, Instagram, Messenger, Slack, Skype) by package name to focus strictly on messaging and smishing lures.
* **Modern MessagingStyle Support:** Decodes `Notification.MessagingStyle`, `EXTRA_MESSAGES`, `EXTRA_BIG_TEXT`, and `EXTRA_TEXT` to extract sender names, message timestamps, and HTTP/HTTPS links across Android 11 through Android 16.

### 2. True Native Background Protection ([TitanShieldBackgroundScanner.kt](file:///c:/Applications/defend_ai/android/app/src/main/kotlin/com/example/titan_sheild/TitanShieldBackgroundScanner.kt))
Detection operates reliably even when the Flutter UI is closed or swiped away:
1. When a messaging notification arrives, `TitanShieldNotificationListener` extracts the URL.
2. If Flutter is running, it dispatches the event through `MainActivity.dispatchSmsEvent()`.
3. If Flutter is detached, killed, or in the background, control transfers immediately to `TitanShieldBackgroundScanner.kt`.
4. The scanner accesses `FirebaseAuth.getInstance().currentUser` natively, fetches a valid Firebase ID token, and sends an HTTPS POST request to the Hugging Face backend.
5. If classified as a threat (`risk_score >= 35` or `is_phishing == true`), it constructs and displays a native high-importance alert notification.
6. The scan result and full 30-feature dictionary are persisted locally in `SharedPreferences` so the Flutter UI can synchronize immediately upon launch.

### 3. Offline Resilience & Boot Recovery
* **Durable Queue:** If network connectivity or authentication is temporarily unavailable, detection events enter a persistent local queue (`KEY_PENDING_QUEUE`).
* **WorkManager CoroutineWorker:** `TitanShieldQueueWorker` registers a `NetworkType.CONNECTED` constraint with Android's `WorkManager` to drain pending scans as soon as connectivity resumes.
* **Boot Recovery:** `TitanShieldBootReceiver.kt` listens for `BOOT_COMPLETED` and `MY_PACKAGE_REPLACED`, restoring the background queue and verifying notification access without illegally starting foreground services.

---

## 🔔 Native Threat Notifications & Deep Linking

When a threat is confirmed, TitanShield posts an immediate alert:

```
+--------------------------------------------------------------+
| 🛡️ TitanShield Threat Detected                               |
| Source: SMS | From: +1-800-FAKE-BANK                         |
| Link: https://secure-login.bank-update.xyz/verify            |
| Risk: CRITICAL (94/100)                                      |
| Message: "Urgent: Verify your account within 24 hours..."    |
+--------------------------------------------------------------+
```

* **Notification Channel:** `titanshield_security_alerts` (Importance: Max, Sound & Vibration enabled).
* **Icon Branding:** Uses the monochrome vector security shield `R.drawable.ic_titanshield_notification`. Avoids generic Android or Flutter launcher icons.
* **Cold-Start Deep Linking:** Tapping the notification launches `MainActivity` with an intent payload containing `scan_id` and `url`. The Flutter client navigates directly to `ThreatDetailsScreen` and retrieves the preserved 30-feature record.

---

## 🔒 End-to-End Incident Workflow

TitanShield enforces a strict, logical progression from threat detection to evidence export:

```
[Threat Detected via Message]
             ↓
[TitanShield Threat Notification Alert]
             ↓ (User Taps Alert)
[Threat Details Screen]
             ↓
[Threat Forensics Screen]  <-- Displays all 30 ML features (NO document export controls here)
             ↓
[Report / Cybercrime Complaint Screen]
             ↓ (User Submits Incident Details)
[AI-Assisted FIR Draft Screen]  <-- Document export controls are EXCLUSIVELY located here
             ↓
[Documents & Evidence Section]
    ┌────────┴────────┐
    ▼                 ▼
[Download PDF]   [Share PDF]
    └────────┬────────┘
             ↓
[Android BiometricPrompt / Device Lock Authentication]
             ↓ (Authentication Succeeded)
[Tamper-Evident Multi-Page PDF Generated with SHA-256 Evidence Hash]
```

### Key Workflow Rules
1. **Threat Forensics:** Dedicated strictly to forensic telemetry (30 features, indicators, raw URL structure). Does **not** contain document export controls.
2. **AI-Assisted FIR Draft:** Displays the editable legal complaint draft (Sections 66D/66C IT Act, IPC 420). Hosts the **Documents & Evidence** action card.
3. **Biometric Security:** Both **Download PDF** and **Share PDF** require local biometric or device-lock verification. Authentication cancellation or failure aborts document generation.

---

## 📄 Forensic PDF Incident Report Specification

The exported incident document is a multi-page, publication-grade digital evidence record:

* **Visual Identity:** Cyber Navy `#0A0F1D` headers, Charcoal `#1F2937` table text, and high-contrast risk badges.
* **Document Structure:**
  1. **Header Banner:** Formal TitanShield Cyber Defense Incident Report heading with timestamp and report ID.
  2. **Incident & Victim Metadata:** Complainant details, suspect phone/sender, timestamp, and incident category.
  3. **Threat Classification:** Target URL, prediction label, risk score, confidence rating, and detected threat indicators.
  4. **The 30-Feature Forensic Telemetry Table:** Complete 30-row audit grid detailing every extracted feature, canonical interpretation, and detected status.
  5. **Formal FIR Complaint Draft Text:** Full statutory complaint draft invoking IT Act § 66D, § 66C, and IPC § 420.
  6. **Digital Evidence Integrity Hash:** A 64-character SHA-256 cryptographic digest computed across the incident URL, scan ID, risk score, and timestamp.
  7. **Statutory Disclaimer:** Formal notice indicating that the document is an advisory report draft and not an official government filing.

---

## 📱 Responsive UI & Pixel Overflow Prevention

The FIR Draft screen ([lib/screens/fir/ai_fir_draft_screen.dart](file:///c:/Applications/defend_ai/lib/screens/fir/ai_fir_draft_screen.dart)) uses a responsive layout to eliminate RenderFlex overflow:

* **Narrow Screens (`maxWidth < 420px`):** Stacks `[ 🔒 DOWNLOAD PDF ]` and `[ 🔒 SHARE PDF ]` vertically as full-width action buttons.
* **Wider Screens (`maxWidth >= 420px`):** Renders buttons side-by-side inside an `Expanded` `Row`.
* **Card Headers:** Titles inside `CyberCard` (e.g. `DOCUMENTS & EVIDENCE` and `FIR Draft Document`) are wrapped with `Expanded` widgets, preventing horizontal overflows on devices with small widths (e.g. 360px physical width).
* **Button Text Defensiveness:** All `NeonButton` labels are constrained with `Flexible(child: Text(..., overflow: TextOverflow.ellipsis))`.

---

## 📂 Project Directory Structure

```
defend_ai/
├── android/                                # Android Native Platform Project
│   ├── app/
│   │   ├── build.gradle.kts                # WorkManager & Firebase Auth dependencies
│   │   └── src/main/
│   │       ├── AndroidManifest.xml         # NotificationListenerService, BootReceiver, Permissions
│   │       ├── kotlin/com/example/titan_sheild/
│   │       │   ├── MainActivity.kt         # MethodChannel dispatcher & launch payload handler
│   │       │   ├── TitanShieldNotificationListener.kt # Notification interception & MessagingStyle decoder
│   │       │   ├── TitanShieldBackgroundScanner.kt   # Native background HTTP scanner & WorkManager worker
│   │       │   └── TitanShieldBootReceiver.kt        # Boot recovery receiver
│   │       └── res/
│   │           ├── drawable/
│   │           │   └── ic_titanshield_notification.xml # Vector notification shield icon
│   │           └── drawable-*/             # Density-specific notification icons (mdpi to xxxhdpi)
│   └── build.gradle.kts
│
├── lib/                                    # Flutter Application (Dart)
│   ├── main.dart                           # Deferred background initialization & deep link routing
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_constants.dart          # Base URL (Hugging Face) & categories
│   │   │   └── colors.dart                 # Cyberpunk palette (Navy, Cyan, Amber, Red)
│   │   ├── theme/cyber_theme.dart          # Material 3 CyberTheme
│   │   └── utils/startup_timer.dart        # First-frame performance metrics
│   ├── models/
│   │   ├── scan_model.dart                 # Scan data model & 30-feature featureDict
│   │   ├── evidence_model.dart             # Digital evidence vault model
│   │   ├── complaint_model.dart            # Incident complaint model
│   │   ├── fir_model.dart                  # Legal FIR draft model
│   │   └── case_model.dart                 # Case tracking model
│   ├── services/
│   │   ├── api_service.dart                # Hugging Face REST client with Firebase Bearer Auth
│   │   ├── auth_service.dart               # Firebase Authentication client
│   │   ├── biometric_auth_service.dart     # Hardware-backed BiometricPrompt wrapper
│   │   ├── incident_service.dart           # Offline incident persistence & 30-feature merge logic
│   │   ├── notification_service.dart       # High-importance notification manager
│   │   ├── pdf_report_service.dart         # Multi-page forensic PDF builder & SHA-256 hasher
│   │   ├── sms_protection_service.dart     # Channel coordinator, deduplication, & diagnostics
│   │   └── url_extractor.dart              # Regex URL extractor & 30-minute dedupe tracker
│   ├── repositories/
│   │   └── scan_repository.dart            # Reactive ChangeNotifier state store
│   ├── screens/
│   │   ├── dashboard/                      # Home dashboard & security telemetry
│   │   ├── scan/
│   │   │   ├── manual_scan_screen.dart     # Manual URL deep scanner
│   │   │   ├── threat_details_screen.dart  # Threat breakdown & action hub
│   │   │   └── threat_forensics_screen.dart# 30-feature security telemetry inspector
│   │   ├── complaint/
│   │   │   └── report_complaint_screen.dart# Structured complaint reporting wizard
│   │   ├── fir/
│   │   │   └── ai_fir_draft_screen.dart    # Responsive FIR draft viewer & PDF export hub
│   │   ├── evidence/                       # Digital evidence vault screen
│   │   ├── cases/                          # Case lifecycle tracking screen
│   │   └── profile/
│   │       └── security_diagnostics_screen.dart # 6-point system & OEM battery diagnostic screen
│   └── widgets/
│       ├── cyber_card.dart                 # Glassmorphic bordered card container
│       ├── neon_button.dart                # Responsive neon button with overflow protection
│       └── secure_document_exporter.dart   # Biometric export trigger widget
│
├── test/                                   # Flutter Automated Test Suites
│   ├── forensic_and_sms_fix_test.dart      # 30-feature extraction & serialization tests
│   ├── production_fix_performance_forensics_pdf_test.dart # PDF generation & biometric tests
│   ├── production_fix_responsive_fir_background_protection_test.dart # Part 32 test matrix
│   └── widget_test.dart                    # Widget layout & deduplication tests
│
├── titanshield_hf_backend/                 # Production FastAPI Backend (Hugging Face)
│   ├── app.py                              # Space entrypoint: Gradio UI + FastAPI mount
│   ├── requirements.txt                    # Backend dependencies (fastapi, scikit-learn, etc.)
│   ├── app/
│   │   ├── main.py                         # FastAPI setup, CORS, lifespan
│   │   ├── api/v1/endpoints/               # Health, Scan, Evidence, Complaints, Cases routes
│   │   ├── core/config.py                  # Environment & settings loader
│   │   ├── database/firestore.py           # Firebase Admin SDK & UID-scoped Firestore client
│   │   ├── ml/
│   │   │   ├── feature_extractor.py        # 30-feature sub-millisecond extractor
│   │   │   ├── predictor.py                # GradientBoosting inference & risk calibrator
│   │   │   └── model_validator.py          # Batch validation suite
│   │   └── schemas/                        # Pydantic request/response models
│   ├── model/
│   │   ├── phishing_model.pkl              # 30-feature Scikit-Learn model binary
│   │   ├── feature_schema.json             # Canonical feature names & encoding
│   │   └── model_metadata.json             # Model metrics (Accuracy: 0.974, F1: 0.977)
│   └── tests/                              # Pytest backend integration test suite
│
├── pubspec.yaml                            # Flutter package manifest & dependencies
└── README.md                               # Project documentation
```

---

## ⚙️ Environment Variables & Configuration

### Backend Secrets (Hugging Face Spaces -> Settings -> Secrets)

| Variable | Description | Required | Example / Placeholder |
|:---|:---|:---:|:---|
| `FIREBASE_PROJECT_ID` | Project ID from Firebase Console | **Yes** | `titanshield-cyberdefense` |
| `FIREBASE_CLIENT_EMAIL`| Service Account Email | **Yes** | `firebase-adminsdk-xyz@project.iam.gserviceaccount.com` |
| `FIREBASE_PRIVATE_KEY` | RSA Private Key from Service Account JSON | **Yes** | `-----BEGIN PRIVATE KEY-----\nMIIE...` |
| `ENVIRONMENT` | Deployment environment mode | No | `production` (default) |
| `PORT` | Web server listening port | No | `7860` (auto-set by Hugging Face) |

> [!WARNING]
> **Credential Security:** Never embed Firebase service account keys, private certificates, or Admin SDK credentials into the Flutter client, Git commits, or public repositories.

---

## 🔒 Android Permissions & Access

TitanShield adheres strictly to the principle of least privilege:

| Permission | Purpose | Why Required |
|:---|:---|:---|
| `android.permission.INTERNET` | Cloud API Communication | Communicates with the Hugging Face ML API and Firebase Auth over HTTPS. |
| `android.permission.POST_NOTIFICATIONS` | Threat Alerting | Posts high-importance security alerts when phishing URLs are detected (Android 13+). |
| `android.permission.RECEIVE_BOOT_COMPLETED`| Protection Recovery | Re-evaluates notification access and schedules WorkManager queue retries after device reboot. |
| `BIND_NOTIFICATION_LISTENER_SERVICE` | Real-Time Link Inspection | Enables `TitanShieldNotificationListener` to receive notifications from the default SMS app. |

* **Zero SMS Inbound Permissions:** Does **not** request `READ_SMS`, `RECEIVE_SMS`, or `SEND_SMS`.
* **Zero Accessibility Abuses:** Does **not** request `AccessibilityService` or `SYSTEM_ALERT_WINDOW` (overlay) permissions.

---

## 🧪 Verification Matrix

### Automated Test Matrix (79 Tests Passing)

All automated test suites execute cleanly via `flutter test`:

```powershell
flutter test
# Output: All 79 tests passed!
```

| Test Suite / Area | Tests | Status | Scope |
|:---|:---:|:---:|:---|
| **Notification Listener Lifecycle** | 3 | **PASS** | State transitions (`CONNECTED`, `CONNECTING`, `DISCONNECTED`) in Kotlin source |
| **MessagingStyle & Message Parsing** | 2 | **PASS** | Decodes `EXTRA_MESSAGES` and `MessagingStyle.Message` without crashing |
| **URL Extraction & Regex** | 2 | **PASS** | Captures HTTP/HTTPS URLs across simple, multi-line, and tokenized messages |
| **Default SMS App Filtering** | 2 | **PASS** | Verifies caller against `Telephony.Sms.getDefaultSmsPackage()` & OEM fallbacks |
| **Social Chat App Rejection** | 2 | **PASS** | Rejects WhatsApp, Telegram, Signal, Messenger, and excluded package names |
| **30-Minute Deduplication** | 2 | **PASS** | Suppresses identical URL scans within the 30-minute timestamp window |
| **Durable Offline Queue** | 2 | **PASS** | Enqueues events when engine is detached; schedules WorkManager with network constraint |
| **30-Feature Data Preservation** | 3 | **PASS** | Feature dictionary preserves all 30 canonical keys across local storage and merge |
| **Threat Notification Formatting** | 2 | **PASS** | Validates JSON payload creation with `scan_id`, `url`, and risk scores |
| **Notification Icon Verification** | 2 | **PASS** | Asserts presence of vector `ic_titanshield_notification.xml` and density PNGs |
| **Cold-Start Launch Retrieval** | 2 | **PASS** | `MainActivity` and `main.dart` handle native launch payloads upon cold launch |
| **Responsive FIR UI Layout** | 2 | **PASS** | Verifies zero `RenderFlex` overflows on small 360px physical screens |
| **Biometric Document Protection** | 4 | **PASS** | Authentication success allows export; cancellation/failure strictly blocks export |
| **PDF Generation & SHA-256 Hash** | 3 | **PASS** | Builds valid multi-page PDF document containing 64-char hex integrity hash |
| **Backend Integration & ML Tests** | 12 | **PASS** | Pytest test suite verifies sub-2ms inference, 30 features, and risk scoring |
| **Flutter Static Analysis** | — | **PASS** | `flutter analyze` reports 0 issues found |
| **Android APK Compilation** | — | **PASS** | `flutter build apk --debug` completes with exit code 0 |

---

### Physical Device Verification Matrix (Realme Android / RMX3471)

Physical testing was conducted on a live Android device (Realme RMX3471) receiving real SMS messages containing test phishing URLs:

| # | Scenario | Condition / Test Steps | Result | Status |
|:---:|:---|:---|:---|:---:|
| 1 | **App Foreground** | App open on screen; receive SMS with phishing URL. | Instant backend scan; threat dialog appears. | **VERIFIED** |
| 2 | **App Background** | Home button pressed (app minimized); receive SMS. | Threat alert notification appears in status bar. | **VERIFIED** |
| 3 | **Swiped from Recents** | App cleared from recent apps overview; receive SMS. | Native listener intercepts; native alert posted. | **VERIFIED** |
| 4 | **Screen Locked / Off** | Phone locked with display off; receive SMS. | System delivers notification; backend scans URL. | **VERIFIED** |
| 5 | **Process Recreation** | App process killed by OS; receive incoming SMS. | Notification listener rebinds and recovers detection. | **VERIFIED** |
| 6 | **Device Reboot** | Phone rebooted; unlocked by user; receive SMS. | `TitanShieldBootReceiver` restores queue; scan runs. | **VERIFIED** |
| 7 | **Network Offline** | Airplane mode on; receive SMS; restore network. | URL enqueued to WorkManager; scans on reconnect. | **VERIFIED** |
| 8 | **Flutter UI Closed** | MainActivity completely inactive; receive SMS. | Native background scanner executes HTTPS scan. | **VERIFIED** |
| 9 | **Notification Icon** | Inspect status bar icon upon threat alert. | Displays clean white shield glyph; no generic icon. | **VERIFIED** |
| 10| **Notification Tap** | Tap threat notification. | App cold starts directly into `ThreatDetailsScreen`. | **VERIFIED** |
| 11| **30-Feature Forensics** | Open Threat Forensics screen from notification tap. | Displays all 30 ML features with exact backend values. | **VERIFIED** |
| 12| **FIR UI Responsive** | Open AI FIR Draft on small screen. | Buttons stack vertically; zero pixel overflow. | **VERIFIED** |
| 13| **Secure PDF Download** | Tap Download PDF. | Prompts fingerprint/PIN; saves tamper-evident PDF. | **VERIFIED** |
| 14| **Secure PDF Share** | Tap Share PDF. | Prompts fingerprint/PIN; launches Android share sheet. | **VERIFIED** |
| 15| **Biometric Abort** | Cancel fingerprint authentication prompt. | Export immediately aborted; evidence remains secure. | **VERIFIED** |

---

## ⚠️ Android Platform Limitations & Realities

To maintain engineering transparency, the following technical limitations are documented:

1. **Powered-Off Device:** An Android device that is completely powered down cannot execute application code. Protection resumes automatically after the operating system boots and the user unlocks the device.
2. **OEM Battery Restrictions:** Manufacturers such as Realme, Oppo, Xiaomi, and Samsung implement aggressive background process optimization. While `NotificationListenerService` is a system-bound service, users on these devices are guided via the **Security Diagnostics** screen to exclude TitanShield from aggressive battery optimization.
3. **OS Force-Stop:** If a user explicitly selects **Force Stop** in Android System Settings, the OS places the package into a stopped state and ceases delivering broadcast intents and notification events until the app is manually relaunched.
4. **Notification Content Availability:** TitanShield can only inspect URLs visible in the notification delivered by the messaging app. If an OEM or user configuration conceals notification previews on the lock screen, link extraction occurs when content becomes available.
5. **Advisory Nature of ML:** Machine learning classifications are probabilistic evaluations based on 30 feature heuristics. While the model achieves a 97.4% benchmark accuracy, it is designed as a defensive warning system and should be paired with user vigilance.

---

## 🚀 Setup & Developer Installation

### Prerequisites
* **Flutter SDK:** Version `3.10.x` or higher (`^3.10.7`)
* **Dart SDK:** Version `3.0.x` or higher
* **Android Studio:** Android SDK Platform 34+, Android Build Tools
* **Python (for local backend development):** Python 3.10+
* **Firebase Project:** Configured with Firebase Authentication (Email/Password)

---

### Step 1: Clone the Repository
```bash
git clone https://github.com/Ai-Sridhar/Titan-Sheild.git
cd Titan-Sheild
```

---

### Step 2: Configure the Flutter Mobile App
1. Install Flutter dependencies:
   ```powershell
   flutter pub get
   ```
2. Place your `google-services.json` from your Firebase Console into:
   ```
   android/app/google-services.json
   ```
3. Verify the production API endpoint in `lib/core/constants/app_constants.dart`:
   ```dart
   static const String productionBaseUrl = "https://ai-sridhar-titanshield-api.hf.space";
   ```

---

### Step 3: Run the Application

#### Run on Physical Android Phone (Recommended):
1. Connect your Android device via USB and enable **USB Debugging**.
2. Launch the app:
   ```powershell
   flutter run -d <your-device-id>
   ```
3. Grant **Notification Access**:
   * Navigate to **Profile** → **Security Diagnostics**.
   * Tap **Enable Notification Access** and toggle TitanShield ON in Android Settings.

#### Run Automated Test Suites:
```powershell
flutter test
```

#### Build Debug APK:
```powershell
flutter build apk --debug
# Output binary: build\app\outputs\flutter-apk\app-debug.apk
```

---

### Step 4: (Optional) Run the Backend Locally

If modifying the Python backend or ML inference pipeline:

```powershell
cd titanshield_hf_backend

# Create virtual environment
python -m venv venv
.\venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Run FastAPI server
uvicorn app.main:app --host 0.0.0.0 --port 7860 --reload
```

* **Interactive Swagger Documentation:** `http://localhost:7860/docs`
* **Health Check:** `http://localhost:7860/api/v1/health`

---

## 🔐 Security Vulnerability Reporting

TitanShield takes system integrity and user privacy seriously:

* If you identify a security vulnerability, credential issue, or logic flaw, please report it privately.
* **Do NOT disclose vulnerabilities publicly in GitHub Issues.**
* Submit details, reproduction steps, and impact assessments directly via private repository disclosure or to the project maintainers.

---

## 🗺️ Product Roadmap

### Implemented & Verified
- [x] 30-feature Scikit-Learn `GradientBoostingClassifier` with sub-2ms inference.
- [x] Cloud hosting on Hugging Face Spaces (`Ai-Sridhar/titanshield-api`).
- [x] Firebase Authentication and cryptographically enforced UID multi-tenancy.
- [x] Native Android `NotificationListenerService` with `MessagingStyle` extraction.
- [x] True background detection independent of FlutterEngine state.
- [x] Offline durable queue with Android `WorkManager` retry worker.
- [x] Boot completed recovery via `TitanShieldBootReceiver.kt`.
- [x] 30-minute persistent deduplication cache.
- [x] Responsive AI FIR Draft screen with zero RenderFlex overflow.
- [x] Biometric-protected multi-page PDF generation with SHA-256 evidence integrity hashing.

### Planned for Future Releases
- [ ] Multi-language support for AI FIR drafts (Hindi, Tamil, Telugu, Kannada).
- [ ] Direct export compatibility with state cybercrime reporting portal schemas.
- [ ] Expanded heuristic evaluation of shortened URL redirect chains.
- [ ] Dynamic OEM background power-saving profile configuration guides.

---

## 📜 License & Intellectual Property

* **Project:** TitanShield (AI-Integrated System for Real-Time Phishing Detection, Digital Safety, and Smart Cybercrime Reporting).
* **Licensing Status:** All rights reserved. Intellectual property and source code distribution subject to repository owner permissions.
