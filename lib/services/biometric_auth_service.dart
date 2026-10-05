import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../core/constants/colors.dart';

/// Real Android Biometric and Device Credential Authentication Service
/// Strictly fulfills Part 11 & Part 19:
/// - Uses Android's official BiometricPrompt framework via local_auth
/// - Supports device biometrics (fingerprint/face) and device credentials (PIN/pattern/password)
/// - Strictly does NOT store, read, or bypass phone credentials
/// - Never implements fake fingerprint UI or hardcoded passwords
class BiometricAuthService {
  static final LocalAuthentication _auth = LocalAuthentication();

  /// Test hook for automated unit and integration tests (Tests 11, 12, 13)
  @visibleForTesting
  static bool? testAuthOverride;

  /// Check whether the device hardware supports biometrics or device credentials
  static Future<bool> canAuthenticate() async {
    if (testAuthOverride != null) return true;
    try {
      final canBio = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      return canBio || isSupported;
    } catch (e) {
      debugPrint('[BiometricAuthService] canAuthenticate error: $e');
      return false;
    }
  }

  /// Request genuine Android BiometricPrompt or Device Credential authentication
  /// Authorizes the current export action ONLY.
  static Future<bool> authenticateForDocumentExport({
    String reason = 'Authentication is required before exporting this protected forensic document.',
  }) async {
    if (testAuthOverride != null) {
      return testAuthOverride!;
    }

    try {
      final didAuth = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false, // Allows device PIN, pattern, or password fallback
          useErrorDialogs: true,
          sensitiveTransaction: true,
        ),
      );
      return didAuth;
    } catch (e) {
      debugPrint('[BiometricAuthService] Biometric prompt error: $e');
      return false;
    }
  }

  /// Displays the required professional security explanation dialog before invoking Android BiometricPrompt
  /// Returns true only if the user confirms AND device authentication succeeds.
  static Future<bool> requestExportAuthorization(BuildContext context) async {
    if (testAuthOverride != null) {
      return testAuthOverride!;
    }

    // 1. Show professional security explanation dialog (Part 11 requirement)
    final bool? proceed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBgElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        title: Row(
          children: const [
            Icon(Icons.lock_person_outlined, color: AppColors.primaryNeon, size: 28),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                "Protect Digital Evidence",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              "Authentication is required before exporting this protected forensic document.\n\nUse your device biometric or device credential.",
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.45,
              ),
            ),
            SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.fingerprint, color: AppColors.primary, size: 20),
                SizedBox(width: 8),
                Text(
                  "Fingerprint • Face • PIN • Pattern • Password",
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel", style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.security, size: 18),
            label: const Text("Authenticate", style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );

    if (proceed != true) {
      return false;
    }

    // 2. Invoke Android BiometricPrompt with device credential fallback
    final authenticated = await authenticateForDocumentExport(
      reason: 'Protect Digital Evidence: Authentication is required before exporting this protected forensic document. Use your device biometric or device credential.',
    );

    return authenticated;
  }
}
