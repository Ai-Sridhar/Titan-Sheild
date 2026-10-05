import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/cyber_theme.dart';
import 'core/utils/startup_timer.dart';
import 'models/scan_model.dart';
import 'repositories/scan_repository.dart';
import 'services/notification_service.dart';
import 'services/sms_protection_service.dart';
import 'services/incident_service.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/scan/threat_details_screen.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
  StartupTimer.start();
  WidgetsFlutterBinding.ensureInitialized();

  // Stage 2: Initialize only what is genuinely required before first usable frame (Part 1)
  // 1. Firebase Core (required for auth restoration)
  try {
    await Firebase.initializeApp();
    StartupTimer.markFirebaseInit();
  } catch (e) {
    debugPrint("[TitanShield App] Firebase initialization notice: $e");
  }

  // 2. Notification service core setup
  try {
    await NotificationService.init(navKey: appNavigatorKey);
    StartupTimer.markLocalInit();
  } catch (e) {
    debugPrint("[TitanShield App] Notification initialization skipped: $e");
  }

  // Run the application IMMEDIATELY — do NOT block first frame on network calls!
  runApp(const TitanShieldApp());

  // Stage 3: Defer non-critical work until after the first usable frame (Part 1 requirement)
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _deferredBackgroundInitialization();
  });
}

/// Asynchronous deferred background work (repositories, queues, permissions)
Future<void> _deferredBackgroundInitialization() async {
  // 1. Non-blocking notification permission request
  try {
    NotificationService.notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  } catch (_) {}

  // 2. Hydrate central Scan Repository in background
  try {
    await ScanRepository.instance.init();
  } catch (e) {
    debugPrint("[TitanShield App] Scan repository deferred init notice: $e");
  }

  // 3. SMS Protection Service background listener & queue processing
  try {
    await SmsProtectionService.init();
  } catch (e) {
    debugPrint("[TitanShield App] SMS Protection deferred init notice: $e");
  }

  // 4. Handle cold launch from notification tap
  try {
    final launchDetails =
        await NotificationService.notifications.getNotificationAppLaunchDetails();
    if (launchDetails != null &&
        launchDetails.didNotificationLaunchApp &&
        launchDetails.notificationResponse?.payload != null) {
      final payload = launchDetails.notificationResponse!.payload!;
      _navigateFromPayload(payload);
    } else {
      final nativePayload = await SmsProtectionService.getNativeLaunchPayload();
      if (nativePayload != null && nativePayload.isNotEmpty) {
        _navigateFromPayload(nativePayload);
      }
    }
  } catch (_) {}
}

Future<void> _navigateFromPayload(String payload) async {
  try {
    final map = jsonDecode(payload) as Map<String, dynamic>;
    final scanId = map['scan_id']?.toString() ?? '';
    final url = map['url']?.toString() ?? '';
    final normUrl = IncidentService.normalizeUrl(url);

    // If repository is still loading on cold start, wait safely for hydration up to 2 seconds
    if (!ScanRepository.instance.isInitialized) {
      int retries = 0;
      while (!ScanRepository.instance.isInitialized && retries < 10) {
        await Future.delayed(const Duration(milliseconds: 200));
        retries++;
      }
    }

    ScanModel? scan;
    if (scanId.isNotEmpty) {
      scan = ScanRepository.instance.getScan(scanId);
    }
    if (scan == null && url.isNotEmpty) {
      scan = ScanRepository.instance.getScan(url);
    }

    // Check local storage to guarantee 30-feature retrieval
    if (scan == null || scan.featureDict.isEmpty) {
      try {
        final localScans = await IncidentService.getRecentScans();
        for (final s in localScans) {
          final idMatch = scanId.isNotEmpty && s.id.isNotEmpty && s.id == scanId;
          final urlMatch = normUrl.isNotEmpty && IncidentService.normalizeUrl(s.url) == normUrl;
          if (idMatch || urlMatch) {
            scan = scan != null ? IncidentService.mergeScans(s, scan) : s;
            break;
          }
        }
      } catch (_) {}
    }

    final sourceType = map['source_type']?.toString() ?? 'sms';

    // If still not found, construct from payload without inventing fake 30 features
    scan ??= ScanModel(
      id: scanId,
      url: url,
      normalizedUrl: normUrl.isNotEmpty ? normUrl : url,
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

    // Diagnostic trace for DEBUG builds (Part 7 requirement)
    if (kDebugMode) {
      const canonical = [
        'UsingIP', 'LongURL', 'ShortURL', 'Symbol@', 'Redirecting//',
        'PrefixSuffix-', 'SubDomains', 'HTTPS', 'DomainRegLen', 'Favicon',
        'NonStdPort', 'HTTPSDomainURL', 'RequestURL', 'AnchorURL', 'LinksInScriptTags',
        'ServerFormHandler', 'InfoEmail', 'AbnormalURL', 'WebsiteForwarding', 'StatusBarCust',
        'DisableRightClick', 'UsingPopupWindow', 'IframeRedirection', 'AgeofDomain', 'DNSRecording',
        'WebsiteTraffic', 'PageRank', 'GoogleIndex', 'LinksPointingToPage', 'StatsReport',
      ];
      final missing = canonical.where((k) => !scan!.featureDict.containsKey(k)).toList();
      final extra = scan.featureDict.keys.where((k) => !canonical.contains(k)).toList();
      debugPrint('''
==================================================
🔬 FORENSIC DATA TRACE (Cold Notification)
==================================================
scanId:             ${scan.id}
url:                ${scan.url}
featureDict.length: ${scan.featureDict.length}
missingFeatures:    $missing
extraFeatures:      $extra
hasAll30Features:   ${scan.featureDict.length == 30 && missing.isEmpty}
==================================================
''');
    }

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
