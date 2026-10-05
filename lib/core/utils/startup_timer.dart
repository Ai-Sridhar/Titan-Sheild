import 'package:flutter/foundation.dart';

/// Diagnostic timing instrumentation for TitanShield startup stages (Part 1 requirement).
/// Only prints logs in DEBUG mode; completely inactive in RELEASE builds.
class StartupTimer {
  static final Stopwatch _stopwatch = Stopwatch();
  static int _firebaseInitMs = 0;
  static int _authRestoreMs = 0;
  static int _localInitMs = 0;
  static int _firstFrameMs = 0;
  static int _firstScreenMs = 0;
  static bool _hasReported = false;

  static void start() {
    _stopwatch.reset();
    _stopwatch.start();
  }

  static void markFirebaseInit() {
    _firebaseInitMs = _stopwatch.elapsedMilliseconds;
  }

  static void markAuthRestore() {
    _authRestoreMs = _stopwatch.elapsedMilliseconds;
  }

  static void markLocalInit() {
    _localInitMs = _stopwatch.elapsedMilliseconds;
  }

  static void markFirstFrame() {
    _firstFrameMs = _stopwatch.elapsedMilliseconds;
  }

  static void markFirstUsableScreen(String screenName) {
    if (_hasReported) return;
    _firstScreenMs = _stopwatch.elapsedMilliseconds;
    _hasReported = true;

    if (kDebugMode) {
      debugPrint('''
==================================================
🚀 TITANSHIELD STARTUP TIMING INSTRUMENTATION
==================================================
Native Launch → Engine Start: ${_stopwatch.elapsedMilliseconds > 0 ? "Active" : "N/A"}
Firebase Core Init:           ${_firebaseInitMs}ms
Auth State Restoration:       ${_authRestoreMs}ms
Essential Local Init:         ${_localInitMs}ms
First Flutter Frame:          ${_firstFrameMs}ms
First Usable Screen ($screenName): ${_firstScreenMs}ms
Total Perceived Startup:      ${_firstScreenMs}ms
==================================================
''');
    }
  }
}
