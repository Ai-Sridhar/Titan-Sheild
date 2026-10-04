# Manual Hugging Face Space Upload Guide (Web Interface Only)

Follow this step-by-step guide to upload and deploy the self-contained TitanShield backend using only your web browser.

**No Git commands, no CLI tools, and no Docker configurations are required.**

---

## Step 1: Open Hugging Face
1. In your browser, navigate to: [https://huggingface.co](https://huggingface.co)
2. Sign in to your account.

---

## Step 2: Create a New Space
1. Click your profile avatar in the top-right corner.
2. Select **New Space** (or navigate to `https://huggingface.co/new-space`).
3. Enter a **Space name** (e.g. `titanshield-backend`).
4. Select the License (e.g. `mit` or `apache-2.0`).

---

## Step 3: Select Gradio Space SDK
1. In the **Space SDK** section, choose **Gradio**.
2. Do **NOT** choose Docker.

---

## Step 4: Hardware Configuration
1. In the **Space hardware** section:
   - Ensure **ZeroGPU** is selected (Free tier on Hugging Face).
   - Do NOT select CPU Basic or any paid hardware tier.
2. The TitanShield engine executes ML inference strictly on CPU without consuming GPU quota.

---

## Step 5: Set Visibility
1. Choose **Public** (recommended so your mobile app can access the API without complex Hugging Face access tokens), OR
2. Choose **Private** if you intend to authenticate through an HF bearer token.

---

## Step 6: Create the Space
1. Click **Create Space** at the bottom of the form.
2. Your new Space repository is created.

---

## Step 7: Open the "Files" Section
1. Inside your new Space, click on the **Files** tab (next to "App" and "Community").

---

## Step 8: Upload the Contents of `titanshield_hf_backend`
1. On the Files page, click **Add file** -> **Upload files**.
2. Open Windows File Explorer and navigate to:
   ```
   C:\Applications\defend_ai\titanshield_hf_backend
   ```
3. Drag and drop the **CONTENTS** of this folder directly into the Hugging Face upload zone:
   - `app.py`
   - `requirements.txt`
   - `README.md`
   - `.gitignore`
   - `.env.example`
   - `DEPLOYMENT.md`
   - `API_CONTRACT.md`
   - `MANUAL_HUGGINGFACE_UPLOAD.md`
   - `model/` (contains `phishing_model.pkl`, `feature_schema.json`, `model_metadata.json`)
   - `app/` (contains `__init__.py`, `main.py`, `api/`, `core/`, `database/`, `ml/`, `schemas/`, `services/`)
   - `tests/` (contains test suite)

*(Tip: In Hugging Face Files interface, you can drag entire folders like `model`, `app`, and `tests` directly into the web browser.)*

4. At the bottom of the upload page, enter a commit message:
   ```
   Deploy TitanShield self-contained production backend
   ```
5. Click **Commit changes to main**.

---

## Step 9: DO NOT Upload `.env`
- Ensure that no `.env` file containing live private keys was dragged into the browser.
- Ensure no raw service account `.json` was uploaded.

---

## Step 10: Configure Secrets
1. In your Hugging Face Space, click the **Settings** tab.
2. Scroll down to **Variables and secrets**.
3. Under **Secrets**, click **New secret** and add the following three secrets:

   | Secret Name | Value |
   |:---|:---|
   | `FIREBASE_PROJECT_ID` | Your Firebase Project ID |
   | `FIREBASE_CLIENT_EMAIL` | Service Account email address |
   | `FIREBASE_PRIVATE_KEY` | Entire private key string including `-----BEGIN PRIVATE KEY-----` and `-----END PRIVATE KEY-----` |

*(Tip: Paste the private key exactly as it appears in your service account JSON file.)*

---

## Step 11: Wait for Build
1. Click the **App** tab.
2. The Space will display **Building**. Hugging Face is installing the packages listed in `requirements.txt`.
3. This typically takes 1 to 2 minutes.

---

## Step 12: Check Logs
1. Click the **Logs** button (or "View logs") at the top right of the Space.
2. Look for the startup message:
   ```
   ============================================================
           TITANSHIELD BACKEND INITIALIZATION
   ============================================================
   ML Model:          GradientBoostingClassifier
   Features:          30 features matching UCI schema
   Feature Ordering:  VERIFIED
   Model Version:     1.0.0
   ML Status:         ONLINE & READY
   ============================================================
   ```

---

## Step 13: Check Space Status
Verify that the badge in the top-left changes to **Running** (green indicator).

---

## Step 14: Test the Health Endpoint
In your browser or terminal, test the public health endpoint:
```
https://<YOUR_HF_USERNAME>-<SPACE_NAME>.hf.space/api/v1/health
```
Expected output:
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

## Step 15: Test Authenticated Scan
Test with a valid Firebase ID Token (e.g. from your Flutter client or Firebase Console):
```bash
curl -X POST "https://<YOUR_HF_USERNAME>-<SPACE_NAME>.hf.space/api/v1/scan" \
  -H "Authorization: Bearer <FIREBASE_ID_TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{"url": "https://example.com"}'
```

---

## Step 16: Obtain the Final Space URL
Your permanent base URL is:
```
https://<YOUR_HF_USERNAME>-<SPACE_NAME>.hf.space
```
(You can find this URL by clicking the three dots menu at the top right of your Space -> "Embed this Space" -> "Direct URL").

---

## Step 17: Configure the Base URL in Flutter
Update your Flutter app's API base URL constant:
```dart
const String titanShieldApiBaseUrl = 'https://<YOUR_HF_USERNAME>-<SPACE_NAME>.hf.space';
```

---

## Step 18: Full End-to-End Verification
Trigger a URL scan from your Flutter mobile app:
1. User logs in with Firebase Auth.
2. Flutter app obtains Firebase ID Token.
3. Flutter sends `POST /api/v1/scan` to Hugging Face.
4. Backend verifies token with Firebase Admin.
5. Extractor generates 30 canonical features.
6. Gradient Boosting Model executes inference.
7. Scan record is saved to user's isolated Firestore subcollection.
8. Result renders live on the Flutter UI.
