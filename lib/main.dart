import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/cyber_theme.dart';
import 'models/scan_model.dart';
import 'repositories/scan_repository.dart';
import 'services/notification_service.dart';
import 'services/sms_protection_service.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/scan/threat_details_screen.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase Core
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint("[TitanShield App] Firebase initialization notice: $e");
  }

  // Initialize Local Notifications and channel
  try {
    await NotificationService.init(navKey: appNavigatorKey);
    await NotificationService.notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  } catch (e) {
    debugPrint("[TitanShield App] Notification initialization skipped: $e");
  }

  // Initialize central Scan Repository
  try {
    await ScanRepository.instance.init();
  } catch (e) {
    debugPrint("[TitanShield App] Scan repository init notice: $e");
  }

  // Initialize SMS Protection Service
  try {
    await SmsProtectionService.init();
  } catch (e) {
    debugPrint("[TitanShield App] SMS Protection init notice: $e");
  }

  runApp(const TitanShieldApp());

  // Handle cold launch from notification tap (Part 32: App is closed)
  try {
    final launchDetails =
        await NotificationService.notifications.getNotificationAppLaunchDetails();
    if (launchDetails != null &&
        launchDetails.didNotificationLaunchApp &&
        launchDetails.notificationResponse?.payload != null) {
      final payload = launchDetails.notificationResponse!.payload!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigateFromPayload(payload);
      });
    }
  } catch (_) {}
}

void _navigateFromPayload(String payload) {
  try {
    final map = jsonDecode(payload) as Map<String, dynamic>;
    final scanId = map['scan_id']?.toString() ?? '';
    final url = map['url']?.toString() ?? '';

    ScanModel? scan;
    if (scanId.isNotEmpty) {
      scan = ScanRepository.instance.getScan(scanId);
    }
    scan ??= ScanRepository.instance.getScan(url);

    final sourceType = map['source_type']?.toString() ?? 'messaging_unknown';

    scan ??= ScanModel(
      id: scanId,
      url: url,
      normalizedUrl: url,
      domain: '',
      prediction: 'phishing',
      label: 'Phishing',
      confidence: 0.95,
      riskScore: (map['risk_score'] as num?)?.toInt() ?? 90,
      riskLevel: map['risk_level']?.toString() ?? 'High',
      isPhishing: true,
      modelVersion: '1.0.0',
      featuresUsed: 30,
      indicators: ['Detected in incoming message notification'],
      highlights: [],
      timestamp: map['timestamp']?.toString() ?? DateTime.now().toIso8601String(),
      scanSource: 'notification',
      sourceType: sourceType,
      sender: map['sender']?.toString(),
    );

    appNavigatorKey.currentState?.push(
      MaterialPageRoute(builder: (_) => ThreatDetailsScreen(scan: scan!)),
    );
  } catch (e) {
    debugPrint('[Main] Error handling notification navigation: $e');
  }
}

class TitanShieldApp extends StatefulWidget {
  const TitanShieldApp({super.key});

  @override
  State<TitanShieldApp> createState() => _TitanShieldAppState();
}

class _TitanShieldAppState extends State<TitanShieldApp> {
  @override
  void initState() {
    super.initState();
    // Listen for foreground & background notification taps (Part 32)
    NotificationService.onNotificationTapped.addListener(_onTapNotification);
  }

  @override
  void dispose() {
    NotificationService.onNotificationTapped.removeListener(_onTapNotification);
    super.dispose();
  }

  void _onTapNotification() {
    final payload = NotificationService.onNotificationTapped.value;
    if (payload != null && payload.isNotEmpty) {
      _navigateFromPayload(payload);
      NotificationService.onNotificationTapped.value = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      title: AppConstants.appName,
      theme: CyberTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}
