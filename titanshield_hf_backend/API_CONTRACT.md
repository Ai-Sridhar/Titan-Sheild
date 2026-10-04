# TitanShield Production API Contract & Integration Specification

This document details the exact REST API specification, authentication protocol, and payload contracts for the TitanShield Backend. The Flutter mobile and web applications use this specification to communicate with the Hugging Face Space.

---

## 1. Base URL & Deployment Topology

### Production Hugging Face Space URL
```
https://<YOUR_HF_USERNAME>-<SPACE_NAME>.hf.space
```

### Local Development URL
```
http://localhost:7860
```

All API routes are prefixed under `/api/v1`. Interactive Swagger documentation is available at `/docs`.

---

## 2. Authentication Protocol

All protected endpoints require a Firebase ID Token passed via the standard HTTP `Authorization` header:

```http
Authorization: Bearer <FIREBASE_ID_TOKEN>
```

### Flutter Authentication Flow
```
Flutter App
    │  1. User authenticates (Email/Pass, Google, Phone, Biometrics)
    ▼
Firebase Authentication SDK
    │  2. Obtains current user ID Token: await user.getIdToken()
    ▼
HTTP Request Header
    │  3. Sets 'Authorization: Bearer <token>'
    ▼
TitanShield Backend (FastAPI)
    │  4. Firebase Admin SDK cryptographically verifies token
    ▼
Verified Claims (UID, Email)
    │  5. Operations strictly scoped to verified UID in Firestore
    ▼
Response Payload
```

### Security Guarantees
- The backend **never** trusts client-supplied user IDs from request parameters or JSON bodies.
- The server-verified `uid` extracted from the Firebase ID token is the sole authority of tenant identity.
- Multi-tenant isolation is enforced at the Firestore collection path: `users/{uid}/*`.

---

## 3. Endpoints Specification

### 3.1 System Health
Check backend operational status and ML model readiness.

- **Method:** `GET`
- **Path:** `/api/v1/health`
- **Auth Required:** No (Public)
- **Response `200 OK`:**
```json
{
  "status": "ok",
  "service": "TitanShield API",
  "model_loaded": true,
  "model_version": "1.0.0",
  "feature_count": 30
}
```

---

### 3.2 Real-Time URL Phishing Scan
Executes real-time 30-feature extraction and `GradientBoostingClassifier` inference.

- **Method:** `POST`
- **Path:** `/api/v1/scan`
- **Auth Required:** Yes (`Bearer <Firebase_ID_Token>`)
- **Headers:**
  ```http
  Authorization: Bearer <Firebase_ID_Token>
  Content-Type: application/json
  ```
- **Request Body:**
```json
{
  "url": "https://secure-login.bank-update.xyz/verify",
  "source": "manual"
}
```
*Note: `source` can be `"manual"`, `"sms"`, `"notification"`, or `"qr"`.*

- **Response `200 OK`:**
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
  "indicators": [
    "Long URL length (>75 chars)",
    "Suspicious TLD (.xyz)",
    "Prefix/Suffix hyphen in domain",
    "Sensitive credential keyword detected"
  ],
  "highlights": [],
  "timestamp": "2026-10-04T15:00:00.000000+00:00"
}
```

- **Risk Level Mapping:**
  - `0 - 34`: Safe (`Low` risk)
  - `35 - 69`: Suspicious (`Medium` / `High` risk)
  - `70 - 100`: Phishing (`High` / `Critical` risk)

---

### 3.3 Batch URL Scan
- **Method:** `POST`
- **Path:** `/api/v1/scan/batch`
- **Auth Required:** Yes (`Bearer <Firebase_ID_Token>`)
- **Request Body:**
```json
{
  "urls": [
    "https://google.com",
    "http://suspicious-reward.top"
  ],
  "source": "batch"
}
```
- **Response `200 OK`:** Array of `ScanResponse` objects.

---

### 3.4 Scan History
Retrieve historical scans belonging exclusively to the authenticated user.

- **Method:** `GET`
- **Path:** `/api/v1/scans?limit=50`
- **Auth Required:** Yes (`Bearer <Firebase_ID_Token>`)
- **Response `200 OK`:** Array of `ScanResponse` objects.

---

### 3.5 Evidence Vault

#### Save Evidence Record
- **Method:** `POST`
- **Path:** `/api/v1/evidence`
- **Auth Required:** Yes (`Bearer <Firebase_ID_Token>`)
- **Request Body:**
```json
{
  "scan_id": "7f8b9c2a-43d1-419a-a82f-2d6a59298410",
  "url": "https://secure-login.bank-update.xyz/verify",
  "risk_level": "Critical",
  "risk_score": 94,
  "source": "SMS Scam Notification",
  "notes": "Received SMS claiming bank account blocked with this link.",
  "file_name": "screenshot_evidence_01.png"
}
```
- **Response `200 OK`:**
```json
{
  "id": "e8d4a1c2-1234-5678-90ab-cdef12345678",
  "scan_id": "7f8b9c2a-43d1-419a-a82f-2d6a59298410",
  "url": "https://secure-login.bank-update.xyz/verify",
  "risk_level": "Critical",
  "risk_score": 94,
  "source": "SMS Scam Notification",
  "notes": "Received SMS claiming bank account blocked with this link.",
  "file_name": "screenshot_evidence_01.png",
  "created_at": "2026-10-04T15:05:00.000000+00:00"
}
```

#### List User Evidence
- **Method:** `GET`
- **Path:** `/api/v1/evidence`
- **Auth Required:** Yes (`Bearer <Firebase_ID_Token>`)
- **Response `200 OK`:** Array of `EvidenceResponse` items.

#### Get Evidence Detail
- **Method:** `GET`
- **Path:** `/api/v1/evidence/{evidence_id}`
- **Auth Required:** Yes (`Bearer <Firebase_ID_Token>`)

#### Delete Evidence Item
- **Method:** `DELETE`
- **Path:** `/api/v1/evidence/{evidence_id}`
- **Auth Required:** Yes (`Bearer <Firebase_ID_Token>`)
- **Response `200 OK`:** `{"status": "deleted", "id": "<evidence_id>"}`

---

### 3.6 Cybercrime Complaints & Incident Cases

#### Register Complaint
- **Method:** `POST`
- **Path:** `/api/v1/complaints`
- **Auth Required:** Yes (`Bearer <Firebase_ID_Token>`)
- **Request Body:**
```json
{
  "category": "Phishing",
  "complainant_name": "Jane Doe",
  "complainant_email": "jane.doe@example.com",
  "complainant_phone": "+91-9876543210",
  "incident_date": "2026-10-04 14:30 UTC",
  "suspect_url": "https://secure-login.bank-update.xyz/verify",
  "description": "Entered net banking credentials on fake webpage received via WhatsApp alert.",
  "financial_loss": 25000.0,
  "evidence_ids": [
    "e8d4a1c2-1234-5678-90ab-cdef12345678"
  ]
}
```
- **Response `200 OK`:**
```json
{
  "id": "c1a2b3c4-5678-90ab-cdef-1234567890ab",
  "category": "Phishing",
  "complainant_name": "Jane Doe",
  "complainant_email": "jane.doe@example.com",
  "complainant_phone": "+91-9876543210",
  "incident_date": "2026-10-04 14:30 UTC",
  "suspect_url": "https://secure-login.bank-update.xyz/verify",
  "description": "Entered net banking credentials on fake webpage received via WhatsApp alert.",
  "financial_loss": 25000.0,
  "evidence_ids": [
    "e8d4a1c2-1234-5678-90ab-cdef12345678"
  ],
  "status": "Draft",
  "case_id": "case-99887766-5544-3322-1100",
  "fir_draft_id": null,
  "created_at": "2026-10-04T15:10:00.000000+00:00",
  "updated_at": "2026-10-04T15:10:00.000000+00:00"
}
```

#### Generate AI-Assisted FIR Draft
Synthesizes complaint specifics, digital evidence, and statutory cybercrime sections into a formal complaint draft.
*Disclaimer: TitanShield generates this document to aid victims in formal reporting; it does not directly transmit reports to law enforcement.*

- **Method:** `POST`
- **Path:** `/api/v1/complaints/{complaint_id}/fir-draft`
- **Auth Required:** Yes (`Bearer <Firebase_ID_Token>`)
- **Request Body (Optional):**
```json
{
  "custom_notes": "Urgent freeze requested on recipient UPI handle."
}
```
- **Response `200 OK`:**
```json
{
  "id": "fir-uuid-1122-3344",
  "complaint_id": "c1a2b3c4-5678-90ab-cdef-1234567890ab",
  "draft_title": "FIR Draft - Phishing (Jane Doe)",
  "sections_invoked": [
    "Information Technology Act 2000 - Section 66D",
    "Information Technology Act 2000 - Section 66C",
    "Indian Penal Code / Bharatiya Nyaya Sanhita - Section 419/420"
  ],
  "fir_content": "================================================================================\n  AI-ASSISTED CYBERCRIME COMPLAINT & FIR DRAFT\n...",
  "disclaimer": "AI-Assisted Draft - Review Before Submission",
  "model_used": "TitanShield Legal Forensics Engine v1.0",
  "created_at": "2026-10-04T15:12:00.000000+00:00",
  "updated_at": "2026-10-04T15:12:00.000000+00:00"
}
```

#### List Cases
- **Method:** `GET`
- **Path:** `/api/v1/cases`
- **Auth Required:** Yes (`Bearer <Firebase_ID_Token>`)

---

## 4. Error Responses

All error responses return structured JSON:

```json
{
  "error": true,
  "status_code": 401,
  "message": "Authentication token required to access this endpoint"
}
```

| HTTP Status | Meaning | Reason |
|:---|:---|:---|
| `400 Bad Request` | Invalid query or business constraint violation | Malformed request parameters |
| `401 Unauthorized` | Missing, expired, or invalid token | Firebase JWT verification failed |
| `403 Forbidden` | Access to resource not permitted | User token lacks necessary rights |
| `404 Not Found` | Resource does not exist or belongs to another user | Strict UID isolation active |
| `422 Unprocessable Content` | Payload validation failure | Missing required fields (e.g. empty URL) |
| `500 Internal Error` | Server execution fault | Internal error (stack trace sanitized) |
| `503 Service Unavailable` | Subsystem unconfigured | Firebase Admin credentials missing |

---

## 5. Dart / Flutter Sample Integration

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class TitanShieldApiService {
  static const String baseUrl = 'https://<YOUR_HF_SPACE>.hf.space';

  Future<Map<String, dynamic>> scanUrl(String targetUrl) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('User is not signed in to Firebase');
    }

    final idToken = await user.getIdToken();

    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/scan'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
      body: jsonEncode({
        'url': targetUrl,
        'source': 'flutter_app',
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Scan failed: ${response.statusCode}');
    }
  }
}
```
