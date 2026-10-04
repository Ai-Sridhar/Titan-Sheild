"""
TitanShield Security & Authentication Module
Enforces strict Firebase Admin SDK token verification and user isolation.
Zero mock/demo authentication bypasses permitted.
"""

import json
import base64
from typing import Optional, Dict, Any
from fastapi import HTTPException, Security, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from app.core.config import settings

security_scheme = HTTPBearer(auto_error=False)


class FirebaseTokenVerifier:
    """
    Production Firebase ID Token Verifier.
    Initializes Firebase Admin SDK using secure credentials and validates incoming JWT tokens.
    """

    def __init__(self):
        self._firebase_app = None
        self._init_error = None
        self._init_firebase()

    def _init_firebase(self):
        """Initialize Firebase Admin SDK from environment credentials or secrets."""
        try:
            import firebase_admin
            from firebase_admin import credentials

            if firebase_admin._apps:
                self._firebase_app = firebase_admin.get_app()
                return

            cred = None

            # Option 1: Explicit Client Email + Private Key + Project ID (HF Secrets format)
            if settings.FIREBASE_PROJECT_ID and settings.FIREBASE_CLIENT_EMAIL and settings.FIREBASE_PRIVATE_KEY:
                clean_key = settings.FIREBASE_PRIVATE_KEY.replace("\\n", "\n")
                cert_dict = {
                    "type": "service_account",
                    "project_id": settings.FIREBASE_PROJECT_ID,
                    "client_email": settings.FIREBASE_CLIENT_EMAIL,
                    "private_key": clean_key,
                    "token_uri": "https://oauth2.googleapis.com/token"
                }
                cred = credentials.Certificate(cert_dict)
                self._firebase_app = firebase_admin.initialize_app(cred)
                return

            # Option 2: JSON Credentials via Secret (raw string or base64 encoded)
            if settings.FIREBASE_CREDENTIALS_JSON:
                raw_json = settings.FIREBASE_CREDENTIALS_JSON.strip()
                if not raw_json.startswith("{"):
                    raw_json = base64.b64decode(raw_json).decode("utf-8")
                cert_dict = json.loads(raw_json)
                cred = credentials.Certificate(cert_dict)
                self._firebase_app = firebase_admin.initialize_app(cred)
                return

            # Option 3: Local or Mounted Credentials File Path
            if settings.FIREBASE_CREDENTIALS_PATH:
                cred = credentials.Certificate(settings.FIREBASE_CREDENTIALS_PATH)
                self._firebase_app = firebase_admin.initialize_app(cred)
                return

            # Option 4: Project ID default credentials
            if settings.FIREBASE_PROJECT_ID:
                self._firebase_app = firebase_admin.initialize_app(options={"projectId": settings.FIREBASE_PROJECT_ID})
                return

            self._init_error = "Firebase Admin SDK credentials not configured in environment."

        except Exception as e:
            self._init_error = f"Failed to initialize Firebase Admin SDK: {str(e)}"
            self._firebase_app = None

    @property
    def is_configured(self) -> bool:
        return self._firebase_app is not None

    def verify_token(self, token: str) -> Dict[str, Any]:
        """
        Verify Firebase ID token against Firebase Authentication servers.
        Strictly returns server-verified claims.
        """
        if not token or not token.strip():
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Authentication token required",
                headers={"WWW-Authenticate": "Bearer"},
            )

        clean_token = token.strip()
        if clean_token.startswith("Bearer "):
            clean_token = clean_token[7:].strip()

        if not clean_token:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Malformed Bearer token",
                headers={"WWW-Authenticate": "Bearer"},
            )

        if self._firebase_app is None:
            # Re-attempt initialization in case credentials were set at runtime
            self._init_firebase()

        if self._firebase_app is None:
            raise HTTPException(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                detail="Authentication service unavailable: Firebase Admin SDK is not configured with valid service account credentials."
            )

        try:
            from firebase_admin import auth
            from firebase_admin.exceptions import FirebaseError

            decoded_token = auth.verify_id_token(clean_token)
            uid = decoded_token.get("uid")
            if not uid:
                raise HTTPException(
                    status_code=status.HTTP_401_UNAUTHORIZED,
                    detail="Invalid token: missing subject UID",
                    headers={"WWW-Authenticate": "Bearer"},
                )

            return {
                "uid": uid,
                "email": decoded_token.get("email", ""),
                "name": decoded_token.get("name", ""),
                "claims": decoded_token
            }

        except auth.ExpiredIdTokenError:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Authentication token has expired",
                headers={"WWW-Authenticate": "Bearer"},
            )
        except auth.RevokedIdTokenError:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Authentication token has been revoked",
                headers={"WWW-Authenticate": "Bearer"},
            )
        except auth.InvalidIdTokenError as e:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail=f"Invalid authentication token: {str(e)}",
                headers={"WWW-Authenticate": "Bearer"},
            )
        except Exception as e:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail=f"Token verification failed: {str(e)}",
                headers={"WWW-Authenticate": "Bearer"},
            )


token_verifier = FirebaseTokenVerifier()


def get_current_user_claims(
    credentials: Optional[HTTPAuthorizationCredentials] = Security(security_scheme)
) -> Dict[str, Any]:
    """
    FastAPI dependency for strictly authenticated endpoints.
    Enforces Bearer authentication and extracts server-verified UID.
    """
    if not credentials or not credentials.credentials:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication token required to access this endpoint",
            headers={"WWW-Authenticate": "Bearer"},
        )

    return token_verifier.verify_token(credentials.credentials)
