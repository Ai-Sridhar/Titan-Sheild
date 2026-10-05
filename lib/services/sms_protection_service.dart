import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/scan_model.dart';
import '../models/evidence_model.dart';
import '../repositories/scan_repository.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'notification_service.dart';
import 'url_extractor.dart';

/// Notification Listener Connection States (Part 11)
enum NotificationListenerState {
  disconnected,
  connecting,
  connected,
}

/// Central SMS Link Protection Service for TitanShield
/// Coordinates Android NotificationListener events, URL extraction, deduplication,
/// real ML backend scanning, global state updates, durable queue, and threat notifications.
class SmsProtectionService {
  static const MethodChannel _channel = MethodChannel('com.titanshield.app/sms_protection');
  static const String _prefEnabledKey = 'titanshield_sms_protection_enabled';
  static const String _prefOfflineQueueKey = 'titanshield_offline_sms_queue';

  static bool _isListening = false;

  // In-memory diagnostic tracker for developer UI (Part 28)
  static Map<String, dynamic> lastDiagnostics = {
    'lastNotificationReceived': null,
    'lastNotificationPackage': null,
    'lastNotificationContainsUrl': false,
    'lastExtractedUrl': null,
    'lastScanStatus': 'IDLE',
    'lastBackendResult': null,
    'lastError': null,
  };

  /// Initialize listener and process any pending offline SMS records
  static Future<void> init() async {
    if (_isListening) return;

    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onSmsReceived':
          final args = call.arguments;
          if (args is Map) {
            final sender = args['sender']?.toString() ?? 'Messaging';
            final message = args['message']?.toString() ?? '';
            final packageName = args['packageName']?.toString();
            final sourceType = args['sourceType']?.toString() ?? 'messaging_unknown';
            final directUrl = args['url']?.toString();
            await processIncomingSms(
              sender: sender,
              message: message,
              packageName: packageName,
              sourceType: sourceType,
              directUrl: directUrl,
            );
          }
          break;
        case 'onNativeNotificationTap':
          final payload = call.arguments?.toString();
          if (payload != null && payload.isNotEmpty) {
            NotificationService.onNotificationTapped.value = payload;
            NotificationService.handlePayloadNavigation(payload);
          }
          break;
        default:
          debugPrint('[SmsProtectionService] Unknown method call: ${call.method}');
      }
    });

    _isListening = true;

    // Drain any completed native background scans
    await drainNativeBackgroundScans();

    // Drain any pending notifications captured by native service while detached
    await drainNativePendingQueue();

    // Process any offline queued scans
    await processOfflineQueue();
  }

  /// Drain any completed scans produced by native background scanner
  static Future<void> drainNativeBackgroundScans() async {
    try {
      final dynamic raw = await _channel.invokeMethod('drainBackgroundScans');
      if (raw is List && raw.isNotEmpty) {
        debugPrint('[SmsProtectionService] Draining ${raw.length} completed native background scans...');
        for (final item in raw) {
          if (item is String && item.isNotEmpty) {
            try {
              final data = jsonDecode(item) as Map<String, dynamic>;
              final scan = ScanModel.fromJson(data);
              await ScanRepository.instance.recordScan(scan);
            } catch (e) {
              debugPrint('[SmsProtectionService] Error parsing background scan: $e');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[SmsProtectionService] drainNativeBackgroundScans notice: $e');
    }
  }

  /// Whether SMS Link Protection is enabled in settings (default: true)
  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefEnabledKey) ?? true;
  }

  /// Set SMS Link Protection enabled/disabled
  static Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefEnabledKey, enabled);
  }

  /// Check whether Android Notification Access permission is granted by OS (Part 12)
  static Future<bool> isNotificationAccessGranted() async {
    try {
      final bool? granted = await _channel.invokeMethod<bool>('isNotificationAccessGranted');
      return granted ?? false;
    } catch (e) {
      debugPrint('[SmsProtectionService] isNotificationAccessGranted error: $e');
      return false;
    }
  }

  /// Check whether NotificationListenerService lifecycle is connected (Part 11)
  static Future<bool> isNotificationListenerConnected() async {
    try {
      final bool? connected = await _channel.invokeMethod<bool>('isNotificationListenerConnected');
      return connected ?? false;
    } catch (e) {
      debugPrint('[SmsProtectionService] isNotificationListenerConnected error: $e');
      return false;
    }
  }

  /// Open Android Notification Access settings screen (Part 13)
  static Future<void> openNotificationAccessSettings() async {
    try {
      await _channel.invokeMethod('openNotificationAccessSettings');
    } catch (e) {
      debugPrint('[SmsProtectionService] openNotificationAccessSettings error: $e');
    }
  }

  /// Retrieve the active/default SMS package name (Part 15)
  static Future<String> getDefaultSmsPackage() async {
    try {
      final String? pkg = await _channel.invokeMethod<String>('getDefaultSmsPackage');
      return (pkg != null && pkg.isNotEmpty) ? pkg : 'Unknown';
    } catch (_) {
      return 'Unknown';
    }
  }

  /// Check whether battery optimization is ignored for TitanShield
  static Future<bool> isBatteryOptimizationIgnored() async {
    try {
      final bool? ignored = await _channel.invokeMethod<bool>('isBatteryOptimizationIgnored');
      return ignored ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Open battery optimization system settings
  static Future<void> requestIgnoreBatteryOptimizations() async {
    try {
      await _channel.invokeMethod('requestIgnoreBatteryOptimizations');
    } catch (_) {}
  }

  /// Get total count of pending un-scanned items across native and Dart queues
  static Future<int> getPendingQueueCount() async {
    int count = 0;
    try {
      final int? nativeCount = await _channel.invokeMethod<int>('getPendingQueueCount');
      count += (nativeCount ?? 0);
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      final dartQueue = prefs.getStringList(_prefOfflineQueueKey) ?? [];
      count += dartQueue.length;
    } catch (_) {}
    return count;
  }

  /// Get native launch payload if app was opened via native threat alert
  static Future<String?> getNativeLaunchPayload() async {
    try {
      final String? payload = await _channel.invokeMethod<String>('getNativeLaunchPayload');
      return payload;
    } catch (_) {
      return null;
    }
  }

  /// Get native diagnostic information
  static Future<Map<String, dynamic>> getNativeDiagnostics() async {
    try {
      final res = await _channel.invokeMethod<Map>('getDiagnostics');
      if (res != null) {
        return Map<String, dynamic>.from(res);
      }
    } catch (_) {}
    return {};
  }

  /// Drain any pending notifications buffered by native TitanShieldNotificationListener (Part 24 & 25)
  static Future<void> drainNativePendingQueue() async {
    try {
      final dynamic raw = await _channel.invokeMethod('drainPendingSms');
      if (raw is List && raw.isNotEmpty) {
        debugPrint('[SmsProtectionService] Draining ${raw.length} pending native messaging items...');
        for (final item in raw) {
          if (item is Map) {
            final sender = item['sender']?.toString() ?? 'Messaging';
            final message = item['message']?.toString() ?? '';
            final packageName = item['packageName']?.toString();
            final sourceType = item['sourceType']?.toString() ?? 'messaging_unknown';
            final directUrl = item['url']?.toString();
            await processIncomingSms(
              sender: sender,
              message: message,
              packageName: packageName,
              sourceType: sourceType,
              directUrl: directUrl,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('[SmsProtectionService] drainNativePendingQueue notice: $e');
    }
  }

  /// Process an incoming messaging notification content (Part 21)
  static Future<void> processIncomingSms({
    required String sender,
    required String message,
    String? packageName,
    String sourceType = 'messaging_unknown',
    String? directUrl,
  }) async {
    final nowIso = DateTime.now().toIso8601String();
    lastDiagnostics['lastNotificationReceived'] = nowIso;
    lastDiagnostics['lastNotificationPackage'] = packageName ?? 'default';

    final enabled = await isEnabled();
    if (!enabled) {
      debugPrint('[SmsProtectionService] Messaging Link Protection is disabled in settings. Skipping.');
      lastDiagnostics['lastScanStatus'] = 'DISABLED';
      return;
    }

    // 1. Extract URLs from message text or direct URL
    final List<String> extractedUrls = [];
    if (directUrl != null && directUrl.trim().isNotEmpty) {
      extractedUrls.add(directUrl.trim());
    } else {
      extractedUrls.addAll(UrlExtractor.extractUrls(message));
    }

    lastDiagnostics['lastNotificationContainsUrl'] = extractedUrls.isNotEmpty;

    if (extractedUrls.isEmpty) {
      lastDiagnostics['lastScanStatus'] = 'NO_URL';
      return;
    }

    // Privacy-safe truncated URL display for diagnostics
    final firstUrl = extractedUrls.first;
    final safeUrl = firstUrl.length > 40 ? '${firstUrl.substring(0, 37)}...' : firstUrl;
    lastDiagnostics['lastExtractedUrl'] = safeUrl;

    debugPrint('[SmsProtectionService] Extracted ${extractedUrls.length} URL(s) from message ($sender, $sourceType): $extractedUrls');

    for (final url in extractedUrls) {
      final normalized = UrlExtractor.normalizeUrl(url);

      // 2. Deduplication check (30-minute window)
      if (UrlExtractor.isDuplicate(normalized, sender: sender)) {
        debugPrint('[SmsProtectionService] Skipping duplicate URL scan within 30-min window: $normalized');
        continue;
      }

      // Mark as scanned to prevent immediate loops
      UrlExtractor.markScanned(normalized, sender: sender);

      // 3. Check Authentication & Connectivity (Part 22)
      final user = AuthService.currentUser;
      if (user == null) {
        debugPrint('[SmsProtectionService] User unauthenticated (AUTH_UNAVAILABLE). Enqueuing to durable local queue.');
        lastDiagnostics['lastScanStatus'] = 'QUEUED';
        lastDiagnostics['lastError'] = 'Authentication unavailable; buffered to pending queue.';
        await _enqueueOffline(normalized, sender, message, sourceType);
        continue;
      }

      try {
        // 4. Call Real TitanShield Hugging Face Backend API
        final ScanModel scanResult = await ApiService.scanUrl(normalized, source: 'notification');

        // Attach local messaging metadata while strictly preserving the 30-feature featureDict
        final excerpt = message.length > 140 ? '${message.substring(0, 137)}...' : message;
        final ScanModel enrichedScan = scanResult.copyWith(
          scanSource: 'notification',
          sourceType: sourceType,
          sender: sender,
          messageExcerpt: excerpt,
          featureDict: scanResult.featureDict,
        );

        // 5. Store in Unified Scan History & Trigger Global UI Update (Part 33)
        await ScanRepository.instance.recordScan(enrichedScan);

        lastDiagnostics['lastScanStatus'] = 'SUCCESS';
        lastDiagnostics['lastBackendResult'] = enrichedScan.riskLevel.toUpperCase();
        lastDiagnostics['lastError'] = null;

        // 6. Threat Classification & High-Importance Notification (Part 30)
        final isThreat = enrichedScan.isPhishing ||
            enrichedScan.riskScore >= 35 ||
            enrichedScan.riskLevel.toLowerCase() == 'medium' ||
            enrichedScan.riskLevel.toLowerCase() == 'high' ||
            enrichedScan.riskLevel.toLowerCase() == 'critical';

        if (isThreat) {
          debugPrint('[SmsProtectionService] ⚠️ THREAT DETECTED: $normalized (Risk: ${enrichedScan.riskLevel}, Source: $sourceType)');

          // Auto-preserve evidence
          try {
            await ApiService.saveEvidence(EvidenceModel(
              id: '',
              scanId: enrichedScan.id,
              url: enrichedScan.url,
              riskLevel: enrichedScan.riskLevel,
              riskScore: enrichedScan.riskScore,
              source: '${enrichedScan.sourceDisplayLabel} Link Protection ($sender)',
              notes: 'Detected via ${enrichedScan.sourceDisplayLabel} notification from $sender. Threat signals: ${enrichedScan.indicators.join(', ')}',
              createdAt: enrichedScan.timestamp,
            ));
          } catch (_) {}

          // Display high-importance TitanShield Security Alert notification with ic_titanshield_notification
          await NotificationService.showThreatAlert(
            url: normalized,
            sender: sender,
            riskLevel: enrichedScan.riskLevel,
            riskScore: enrichedScan.riskScore,
            messageExcerpt: excerpt,
            scanId: enrichedScan.id,
            sourceType: sourceType,
          );
        } else {
          // Safe URL: Store in history only; DO NOT alert or interrupt user
          debugPrint('[SmsProtectionService] Verified SAFE: $normalized. Stored in history without alerting.');
        }
      } catch (e) {
        debugPrint('[SmsProtectionService] Error scanning messaging URL ($normalized): $e. Buffering to offline queue.');
        lastDiagnostics['lastScanStatus'] = 'QUEUED';
        lastDiagnostics['lastError'] = e.toString().replaceAll('Exception: ', '');
        await _enqueueOffline(normalized, sender, message, sourceType);
      }
    }
  }

  // --- Offline Queue Management (Part 25) ---

  static Future<void> _enqueueOffline(String url, String sender, String message, String sourceType) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> queue = prefs.getStringList(_prefOfflineQueueKey) ?? [];

      final item = jsonEncode({
        'url': url,
        'sender': sender,
        'message': message,
        'messageExcerpt': message.length > 140 ? '${message.substring(0, 137)}...' : message,
        'sourceType': sourceType,
        'timestamp': DateTime.now().toIso8601String(),
        'notificationSource': 'NotificationListenerService',
        'status': 'pending',
        'retryCount': 0,
      });

      if (!queue.contains(item)) {
        queue.add(item);
        await prefs.setStringList(_prefOfflineQueueKey, queue);
        debugPrint('[SmsProtectionService] Added to offline queue. Total pending: ${queue.length}');
      }
    } catch (e) {
      debugPrint('[SmsProtectionService] Error saving to offline queue: $e');
    }
  }

  /// Drain and scan all pending offline URLs once connection/auth is restored
  static Future<void> processOfflineQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> queue = prefs.getStringList(_prefOfflineQueueKey) ?? [];
      if (queue.isEmpty) return;

      if (AuthService.currentUser == null) return;

      debugPrint('[SmsProtectionService] Processing ${queue.length} offline queued items...');
      final List<String> remaining = [];

      for (final raw in queue) {
        try {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          final url = map['url']?.toString() ?? '';
          final sender = map['sender']?.toString() ?? 'Messaging';
          final message = map['message']?.toString() ?? map['messageExcerpt']?.toString() ?? '';
          final sourceType = map['sourceType']?.toString() ?? 'messaging_unknown';

          if (url.isNotEmpty) {
            final scanResult = await ApiService.scanUrl(url, source: 'notification');
            final excerpt = message.length > 140 ? '${message.substring(0, 137)}...' : message;
            final enriched = scanResult.copyWith(
              scanSource: 'notification',
              sourceType: sourceType,
              sender: sender,
              messageExcerpt: excerpt,
              featureDict: scanResult.featureDict,
            );
            await ScanRepository.instance.recordScan(enriched);

            if (enriched.isPhishing || enriched.riskScore >= 35) {
              await NotificationService.showThreatAlert(
                url: url,
                sender: sender,
                riskLevel: enriched.riskLevel,
                riskScore: enriched.riskScore,
                messageExcerpt: excerpt,
                scanId: enriched.id,
                sourceType: sourceType,
              );
            }
          }
        } catch (_) {
          // Keep item in queue on transient network errors
          remaining.add(raw);
        }
      }

      await prefs.setStringList(_prefOfflineQueueKey, remaining);
    } catch (e) {
      debugPrint('[SmsProtectionService] Error processing offline queue: $e');
    }
  }

  /// Run 6-point Protection Diagnostic (Part 29)
  /// Checks listener permission, connection, default messaging pkg, auth, backend reachability, notification capability.
  static Future<Map<String, dynamic>> runProtectionDiagnostic() async {
    final Map<String, dynamic> results = {};

    // 1. Notification Listener Permission
    final isPermissionGranted = await isNotificationAccessGranted();
    results['notificationAccessGranted'] = isPermissionGranted;

    // 2. Listener Connection
    final isConnected = await isNotificationListenerConnected();
    results['notificationListenerConnected'] = isConnected;

    // 3. Default Messaging Package
    final defaultPkg = await getDefaultSmsPackage();
    results['defaultMessagingPackage'] = defaultPkg;

    // 4. Firebase Auth Availability
    bool isAuthAvailable = false;
    String? userEmail;
    try {
      final user = AuthService.currentUser;
      isAuthAvailable = user != null;
      userEmail = user?.email;
    } catch (_) {
      isAuthAvailable = false;
    }
    results['firebaseAuthAvailable'] = isAuthAvailable;
    results['currentUserEmail'] = userEmail;

    // 5. Backend Reachability
    bool isBackendReachable = false;
    String backendStatus = 'Unknown';
    try {
      final health = await ApiService.checkHealth();
      backendStatus = health['status']?.toString() ?? 'disconnected';
      isBackendReachable = (health['status'] == 'healthy' || health['status'] == 'ok' || health['model_loaded'] == true);
    } catch (e) {
      backendStatus = 'Error: $e';
    }
    results['backendStatus'] = backendStatus;
    results['backendReachable'] = isBackendReachable;

    // 6. Notification Posting Capability
    bool notificationPostingAvailable = true;
    try {
      final granted = await NotificationService.notifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.areNotificationsEnabled();
      notificationPostingAvailable = granted ?? true;
    } catch (_) {}
    results['notificationPostingAvailable'] = notificationPostingAvailable;

    return results;
  }
}
