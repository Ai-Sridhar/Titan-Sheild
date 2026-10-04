import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/scan_model.dart';
import '../models/evidence_model.dart';
import '../repositories/scan_repository.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'notification_service.dart';
import 'url_extractor.dart';

/// Central SMS Link Protection Service for TitanShield
/// Coordinates Android NotificationListener events, URL extraction, deduplication,
/// real ML backend scanning, global state updates, and threat notifications.
class SmsProtectionService {
  static const MethodChannel _channel = MethodChannel('com.titanshield.app/sms_protection');
  static const String _prefEnabledKey = 'titanshield_sms_protection_enabled';
  static const String _prefOfflineQueueKey = 'titanshield_offline_sms_queue';

  static bool _isListening = false;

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
            await processIncomingSms(
              sender: sender,
              message: message,
              packageName: packageName,
              sourceType: sourceType,
            );
          }
          break;
        default:
          debugPrint('[SmsProtectionService] Unknown method call: ${call.method}');
      }
    });

    _isListening = true;

    // Drain any pending notifications captured by native service while detached
    await drainNativePendingQueue();

    // Process any offline queued scans
    await processOfflineQueue();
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

  /// Check whether Android Notification Access permission is granted
  static Future<bool> isNotificationAccessGranted() async {
    try {
      final bool? granted = await _channel.invokeMethod<bool>('isNotificationAccessGranted');
      return granted ?? false;
    } catch (e) {
      debugPrint('[SmsProtectionService] isNotificationAccessGranted error: $e');
      return false;
    }
  }

  /// Open Android Notification Access settings screen
  static Future<void> openNotificationAccessSettings() async {
    try {
      await _channel.invokeMethod('openNotificationAccessSettings');
    } catch (e) {
      debugPrint('[SmsProtectionService] openNotificationAccessSettings error: $e');
    }
  }

  /// Retrieve the active/default SMS package name
  static Future<String> getDefaultSmsPackage() async {
    try {
      final String? pkg = await _channel.invokeMethod<String>('getDefaultSmsPackage');
      return pkg ?? 'Default SMS App';
    } catch (_) {
      return 'Default SMS App';
    }
  }

  /// Simulate an incoming SMS notification (useful for testing and verification)
  static Future<void> simulateSmsNotification({
    required String sender,
    required String message,
  }) async {
    try {
      await _channel.invokeMethod('simulateSms', {
        'sender': sender,
        'message': message,
      });
    } catch (e) {
      // Direct fallback processing in Dart
      await processIncomingSms(sender: sender, message: message);
    }
  }

  /// Drain any pending notifications buffered by native TitanShieldNotificationListener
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
            await processIncomingSms(
              sender: sender,
              message: message,
              packageName: packageName,
              sourceType: sourceType,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('[SmsProtectionService] drainNativePendingQueue notice: $e');
    }
  }

  /// Process an incoming messaging notification content
  static Future<void> processIncomingSms({
    required String sender,
    required String message,
    String? packageName,
    String sourceType = 'messaging_unknown',
  }) async {
    final enabled = await isEnabled();
    if (!enabled) {
      debugPrint('[SmsProtectionService] Messaging Link Protection is disabled in settings. Skipping.');
      return;
    }

    // 1. Extract URLs from message text
    final extractedUrls = UrlExtractor.extractUrls(message);
    if (extractedUrls.isEmpty) {
      return;
    }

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

      // 3. Check Authentication & Connectivity
      final user = AuthService.currentUser;
      if (user == null) {
        debugPrint('[SmsProtectionService] User unauthenticated. Enqueuing to offline buffer.');
        await _enqueueOffline(normalized, sender, message, sourceType);
        continue;
      }

      try {
        // 4. Call Real TitanShield Hugging Face Backend API
        final ScanModel scanResult = await ApiService.scanUrl(normalized, source: 'notification');

        // Attach local messaging metadata
        final excerpt = message.length > 140 ? '${message.substring(0, 137)}...' : message;
        final ScanModel enrichedScan = scanResult.copyWith(
          scanSource: 'notification',
          sourceType: sourceType,
          sender: sender,
          messageExcerpt: excerpt,
        );

        // 5. Store in Unified Scan History & Trigger Global UI Update
        await ScanRepository.instance.recordScan(enrichedScan);

        // 6. Threat Classification & Notification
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

          // Display high-importance TitanShield Security Alert notification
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
        await _enqueueOffline(normalized, sender, message, sourceType);
      }
    }
  }

  // --- Offline Queue Management ---

  static Future<void> _enqueueOffline(String url, String sender, String message, String sourceType) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> queue = prefs.getStringList(_prefOfflineQueueKey) ?? [];

      final item = jsonEncode({
        'url': url,
        'sender': sender,
        'message': message,
        'sourceType': sourceType,
        'timestamp': DateTime.now().toIso8601String(),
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
          final message = map['message']?.toString() ?? '';
          final sourceType = map['sourceType']?.toString() ?? 'messaging_unknown';

          if (url.isNotEmpty) {
            final scanResult = await ApiService.scanUrl(url, source: 'notification');
            final excerpt = message.length > 140 ? '${message.substring(0, 137)}...' : message;
            final enriched = scanResult.copyWith(
              scanSource: 'notification',
              sourceType: sourceType,
              sender: sender,
              messageExcerpt: excerpt,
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
          // If still failing, keep in remaining queue
          remaining.add(raw);
        }
      }

      await prefs.setStringList(_prefOfflineQueueKey, remaining);
    } catch (e) {
      debugPrint('[SmsProtectionService] Error processing offline queue: $e');
    }
  }
}
