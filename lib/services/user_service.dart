import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

class UserService {
  static const String _userProfilePrefix = "titanshield_user_profile_";
  static const String _activeUidKey = "titanshield_active_uid";

  /// Save or update user profile locally and associate with UID
  static Future<void> saveProfile(UserProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_userProfilePrefix${profile.uid}', jsonEncode(profile.toJson()));
      await prefs.setString(_activeUidKey, profile.uid);
      debugPrint("[UserService] Profile saved successfully for UID: ${profile.uid}");
    } catch (e) {
      debugPrint("[UserService] Error saving profile: $e");
      rethrow;
    }
  }

  /// Get user profile by UID
  static Future<UserProfile?> getProfile(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString('$_userProfilePrefix$uid');
      if (data != null && data.isNotEmpty) {
        return UserProfile.fromJson(jsonDecode(data));
      }
    } catch (e) {
      debugPrint("[UserService] Error retrieving profile for UID $uid: $e");
    }
    return null;
  }

  /// Check if user has completed first-time setup
  static Future<bool> isProfileCompleted(String uid) async {
    final profile = await getProfile(uid);
    return profile?.profileCompleted ?? false;
  }

  /// Clear active user session
  static Future<void> clearActiveSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_activeUidKey);
    } catch (_) {}
  }
}
