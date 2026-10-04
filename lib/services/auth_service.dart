import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'user_service.dart';
import '../models/user_profile.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Stream of authentication state changes
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Current authenticated user
  static User? get currentUser => _auth.currentUser;

  /// Current user UID
  static String? get currentUid => _auth.currentUser?.uid;

  /// Check if user is logged in
  static bool get isLoggedIn => _auth.currentUser != null;

  /// Check if current user email is verified
  static bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;

  /// Reload user state to check verification
  static Future<void> reloadUser() async {
    await _auth.currentUser?.reload();
  }

  /// Get current Firebase ID Token for backend API authorization
  static Future<String?> getIdToken({bool forceRefresh = false}) async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        return await user.getIdToken(forceRefresh);
      }
      return null;
    } catch (e) {
      debugPrint("[AuthService] Failed to retrieve Firebase ID token: $e");
      return null;
    }
  }


  /// Real Firebase Registration
  static Future<UserCredential> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final user = credential.user;
      if (user != null) {
        // Update Firebase display name
        await user.updateDisplayName(fullName.trim());

        // Send verification email
        try {
          await user.sendEmailVerification();
        } catch (e) {
          debugPrint("[AuthService] Notice sending verification email: $e");
        }

        // Initialize User Profile document with profileCompleted = false
        final initialProfile = UserProfile(
          uid: user.uid,
          fullName: fullName.trim(),
          email: email.trim(),
          phone: phone?.trim(),
          profileCompleted: false,
          createdAt: DateTime.now().toIso8601String(),
          updatedAt: DateTime.now().toIso8601String(),
        );

        await UserService.saveProfile(initialProfile);
      }

      return credential;
    } on FirebaseAuthException catch (e) {
      debugPrint("[AuthService] Registration failed (${e.code}): ${e.message}");
      throw Exception(getFriendlyErrorMessage(e.code));
    } catch (e) {
      debugPrint("[AuthService] Unexpected registration error: $e");
      throw Exception("Registration failed. Please check your network connection.");
    }
  }

  /// Real Firebase Login
  static Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      debugPrint("[AuthService] Login failed (${e.code}): ${e.message}");
      throw Exception(getFriendlyErrorMessage(e.code));
    } catch (e) {
      debugPrint("[AuthService] Unexpected login error: $e");
      throw Exception("Authentication failed. Please check your credentials.");
    }
  }

  /// Send Password Reset Email
  static Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      debugPrint("[AuthService] Password reset failed (${e.code}): ${e.message}");
      throw Exception(getFriendlyErrorMessage(e.code));
    } catch (e) {
      throw Exception("Failed to send password reset email. Please try again.");
    }
  }

  /// Resend Verification Email
  static Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      try {
        await user.sendEmailVerification();
      } on FirebaseAuthException catch (e) {
        throw Exception(getFriendlyErrorMessage(e.code));
      }
    }
  }

  /// Get current user profile details
  static Future<UserProfile?> getCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    UserProfile? profile = await UserService.getProfile(user.uid);
    if (profile == null) {
      // Create baseline profile if not yet created
      profile = UserProfile(
        uid: user.uid,
        fullName: user.displayName ?? user.email?.split('@')[0] ?? "User",
        email: user.email ?? "",
        profileCompleted: false,
        createdAt: DateTime.now().toIso8601String(),
        updatedAt: DateTime.now().toIso8601String(),
      );
      await UserService.saveProfile(profile);
    }
    return profile;
  }

  /// Real Logout
  static Future<void> logout() async {
    try {
      await UserService.clearActiveSession();
      await _auth.signOut();
    } catch (e) {
      debugPrint("[AuthService] Error during logout: $e");
    }
  }

  /// Map Firebase Auth codes to clear, professional user-facing messages
  static String getFriendlyErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
      case 'invalid-credential':
        return "No account found matching this email and password.";
      case 'wrong-password':
        return "Incorrect password. Please verify your password.";
      case 'invalid-email':
        return "Please enter a valid email address.";
      case 'email-already-in-use':
        return "An account already exists with this email address.";
      case 'weak-password':
        return "The password is too weak. Please use at least 6 characters with numbers or symbols.";
      case 'user-disabled':
        return "This account has been disabled. Please contact support.";
      case 'too-many-requests':
        return "Too many failed attempts. Please wait a few minutes before trying again.";
      case 'network-request-failed':
        return "Network connection error. Please check your internet connection.";
      default:
        return "Authentication operation failed. Please try again.";
    }
  }
}