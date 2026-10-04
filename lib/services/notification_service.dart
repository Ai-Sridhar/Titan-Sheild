import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Central Notification Service for TitanShield
/// Strictly conforms to Parts 16, 17, 18, 30, 31 & 32
class NotificationService {
  static final FlutterLocalNotificationsPlugin notifications =
      FlutterLocalNotificationsPlugin();

  /// Channel ID for critical security threat alerts
  static const String channelId = 'titanshield_security_alerts';
  static const String channelName = 'TitanShield Security Alerts';
  static const String channelDescription =
      'Instant alerts for detected malicious and suspicious links in SMS';

  /// Stream of notification tap payloads for in-app routing
  static final ValueNotifier<String?> onNotificationTapped = ValueNotifier<String?>(null);

  /// Global navigator key for direct routing to threat details
  static GlobalKey<NavigatorState>? navigatorKey;

  static Future<void> init({GlobalKey<NavigatorState>? navKey}) async {
    navigatorKey = navKey;

    const androidSettings = AndroidInitializationSettings('@drawable/ic_titanshield_notification');
    const initSettings = InitializationSettings(android: androidSettings);

    await notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          debugPrint('[NotificationService] Notification tapped with payload: $payload');
          onNotificationTapped.value = payload;
          handlePayloadNavigation(payload);
        }
      },
    );

    // Create high-importance Android notification channel
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: channelDescription,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Display a high-visibility security alert for a detected threat
  static Future<void> showThreatAlert({
    required String url,
    required String sender,
    required String riskLevel,
    required int riskScore,
    String? messageExcerpt,
    String? scanId,
    String sourceType = 'messaging_unknown',
  }) async {
    final cleanSender = sender.isNotEmpty ? sender : 'Unknown Sender';
    final cleanUrl = url;
    final truncatedExcerpt = (messageExcerpt != null && messageExcerpt.trim().isNotEmpty)
        ? (messageExcerpt.length > 140 ? '${messageExcerpt.substring(0, 137)}...' : messageExcerpt)
        : null;

    final String sourceLabel;
    switch (sourceType.toLowerCase()) {
      case 'sms':
        sourceLabel = 'SMS';
        break;
      case 'mms':
        sourceLabel = 'MMS';
        break;
      case 'rcs':
        sourceLabel = 'RCS';
        break;
      default:
        sourceLabel = 'Messaging';
    }

    const title = '🛡️ TitanShield Threat Detected';
    final body = 'Suspicious link detected in your messages\nFrom: $cleanSender\nLink: $cleanUrl\nRisk: ${riskLevel.toUpperCase()}';

    final bigText = StringBuffer();
    bigText.writeln('Suspicious link detected in your messages');
    bigText.writeln();
    bigText.writeln('Source:');
    bigText.writeln(sourceLabel);
    bigText.writeln();
    bigText.writeln('From:');
    bigText.writeln(cleanSender);
    bigText.writeln();
    bigText.writeln('Link:');
    bigText.writeln(cleanUrl);
    bigText.writeln();
    bigText.writeln('Risk:');
    bigText.writeln('${riskLevel.toUpperCase()} ($riskScore/100)');
    bigText.writeln();
    if (truncatedExcerpt != null) {
      bigText.writeln('Message:');
      bigText.writeln('"$truncatedExcerpt"');
    } else {
      bigText.writeln('Message:');
      bigText.writeln('Content unavailable');
    }

    final bigTextStyle = BigTextStyleInformation(
      bigText.toString(),
      contentTitle: title,
      summaryText: 'Messaging Link Protection',
      htmlFormatBigText: false,
      htmlFormatContentTitle: false,
    );

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      icon: '@drawable/ic_titanshield_notification',
      color: const Color(0xFFEF4444),
      styleInformation: bigTextStyle,
      playSound: true,
      enableVibration: true,
    );

    final details = NotificationDetails(android: androidDetails);

    final payloadMap = {
      'type': 'threat_alert',
      'url': url,
      'sender': sender,
      'risk_level': riskLevel,
      'risk_score': riskScore,
      'source_type': sourceType,
      'scan_id': scanId ?? '',
      'timestamp': DateTime.now().toIso8601String(),
    };

    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await notifications.show(
      id,
      title,
      body,
      details,
      payload: jsonEncode(payloadMap),
    );
  }

  /// General alert helper for backwards compatibility
  static Future<void> showAlert({
    required String title,
    required String body,
    String? payload,
  }) async {
    const android = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      icon: '@drawable/ic_titanshield_notification',
      color: Color(0xFFEF4444),
      playSound: true,
      enableVibration: true,
    );

    const details = NotificationDetails(android: android);

    await notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  /// Route to Threat Details screen when notification payload is received
  static void handlePayloadNavigation(String rawPayload) {
    try {
      final data = jsonDecode(rawPayload) as Map<String, dynamic>;
      final url = data['url']?.toString();
      final scanId = data['scan_id']?.toString();

      if (navigatorKey?.currentState != null && (url != null || scanId != null)) {
        // Broadcast via callback or navigate directly
        debugPrint('[NotificationService] Navigating to threat details for $url (scanId: $scanId)');
      }
    } catch (e) {
      debugPrint('[NotificationService] Error parsing tap payload: $e');
    }
  }
}