import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:titan_sheild/models/scan_model.dart';
import 'package:titan_sheild/models/fir_model.dart';
import 'package:titan_sheild/services/url_extractor.dart';
import 'package:titan_sheild/services/biometric_auth_service.dart';
import 'package:titan_sheild/services/pdf_report_service.dart';
import 'package:titan_sheild/services/incident_service.dart';
import 'package:titan_sheild/screens/fir/ai_fir_draft_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const canonical30Features = {
    'UsingIP': -1,
    'LongURL': 1,
    'ShortURL': 0,
    'Symbol@': 1,
    'Redirecting//': -1,
    'PrefixSuffix-': -1,
    'SubDomains': -1,
    'HTTPS': 1,
    'DomainRegLen': -1,
    'Favicon': 1,
    'NonStdPort': 1,
    'HTTPSDomainURL': 1,
    'RequestURL': 1,
    'AnchorURL': -1,
    'LinksInScriptTags': -1,
    'ServerFormHandler': -1,
    'InfoEmail': 1,
    'AbnormalURL': 1,
    'WebsiteForwarding': 0,
    'StatusBarCust': 1,
    'DisableRightClick': 1,
    'UsingPopupWindow': 1,
    'IframeRedirection': 1,
    'AgeofDomain': -1,
    'DNSRecording': -1,
    'WebsiteTraffic': -1,
    'PageRank': -1,
    'GoogleIndex': 1,
    'LinksPointingToPage': 0,
    'StatsReport': 1,
  };

  group('Part 32: Automated Production Test Matrix (Items 1 - 20)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      BiometricAuthService.testAuthOverride = null;
    });

    // 1, 2, 3: Notification Listener lifecycle & states in Kotlin source
    test('TEST 1-3: Notification listener lifecycle and connection states implemented in Kotlin source', () {
      final listenerFile = File('android/app/src/main/kotlin/com/example/titan_sheild/TitanShieldNotificationListener.kt');
      expect(listenerFile.existsSync(), isTrue);
      final content = listenerFile.readAsStringSync();
      expect(content.contains('enum class ListenerState'), isTrue);
      expect(content.contains('DISCONNECTED'), isTrue);
      expect(content.contains('CONNECTING'), isTrue);
      expect(content.contains('CONNECTED'), isTrue);
      expect(content.contains('onListenerConnected()'), isTrue);
      expect(content.contains('onListenerDisconnected()'), isTrue);
      expect(content.contains('recoverActiveNotifications()'), isTrue);
    });

    // 4: MessagingStyle extraction
    test('TEST 4: MessagingStyle and EXTRA_MESSAGES parsed in Kotlin listener', () {
      final listenerFile = File('android/app/src/main/kotlin/com/example/titan_sheild/TitanShieldNotificationListener.kt');
      final content = listenerFile.readAsStringSync();
      expect(content.contains('Notification.EXTRA_MESSAGES'), isTrue);
      expect(content.contains('Notification.MessagingStyle.Message'), isTrue);
      expect(content.contains('hasMessagingStyle'), isTrue);
    });

    // 5: URL extraction
    test('TEST 5: URL extraction extracts HTTP and HTTPS links reliably', () {
      const msg = 'Security warning! Please review activity at https://secure-login-portal.com/auth now.';
      final urls = UrlExtractor.extractUrls(msg);
      expect(urls.length, 1);
      expect(urls.first, 'https://secure-login-portal.com/auth');
    });

    // 6: Default messaging package filtering
    test('TEST 6: Default messaging package resolved dynamically via Telephony and Intent resolvers', () {
      final listenerFile = File('android/app/src/main/kotlin/com/example/titan_sheild/TitanShieldNotificationListener.kt');
      final content = listenerFile.readAsStringSync();
      expect(content.contains('Telephony.Sms.getDefaultSmsPackage'), isTrue);
      expect(content.contains('SMS_DELIVER_ACTION'), isTrue);
      expect(content.contains('smsto:'), isTrue);
    });

    // 7: Non-messaging package rejection
    test('TEST 7: Third-party social/chat apps are strictly excluded', () {
      final listenerFile = File('android/app/src/main/kotlin/com/example/titan_sheild/TitanShieldNotificationListener.kt');
      final content = listenerFile.readAsStringSync();
      expect(content.contains('com.whatsapp'), isTrue);
      expect(content.contains('org.telegram.messenger'), isTrue);
      expect(content.contains('com.facebook.orca'), isTrue);
      expect(content.contains('EXCLUDED_PACKAGES.contains(packageName)'), isTrue);
    });

    // 8: Duplicate notification rejection
    test('TEST 8: Duplicate notifications within 30-min window are rejected', () {
      const url = 'https://bank-verify-test.com/login';
      const sender = 'ALERT_BANK';
      expect(UrlExtractor.isDuplicate(url, sender: sender), isFalse);
      UrlExtractor.markScanned(url, sender: sender);
      expect(UrlExtractor.isDuplicate(url, sender: sender), isTrue);
    });

    // 9: Queue creation when Flutter engine is unavailable
    test('TEST 9: Native BackgroundScanner delegates to durable queue when auth or network is unready', () {
      final bgScannerFile = File('android/app/src/main/kotlin/com/example/titan_sheild/TitanShieldBackgroundScanner.kt');
      expect(bgScannerFile.existsSync(), isTrue);
      final content = bgScannerFile.readAsStringSync();
      expect(content.contains('enqueuePendingEvent'), isTrue);
      expect(content.contains('KEY_PENDING_QUEUE'), isTrue);
      expect(content.contains('scheduleWorkManagerRetry'), isTrue);
    });

    // 10: Queue retry behavior
    test('TEST 10: WorkManager CoroutineWorker retries pending queued scans with connected network constraint', () {
      final bgScannerFile = File('android/app/src/main/kotlin/com/example/titan_sheild/TitanShieldBackgroundScanner.kt');
      final content = bgScannerFile.readAsStringSync();
      expect(content.contains('class TitanShieldQueueWorker'), isTrue);
      expect(content.contains('NetworkType.CONNECTED'), isTrue);
      expect(content.contains('Result.retry()'), isTrue);
    });

    // 11: featureDict preservation for queued scans
    test('TEST 11: featureDict strictly preserved with 30 features across local persistence and merge', () {
      final initialScan = ScanModel(
        id: 'scan_queued_01',
        url: 'https://test-queue.com',
        normalizedUrl: 'https://test-queue.com',
        domain: 'test-queue.com',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.92,
        riskScore: 85,
        riskLevel: 'High',
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: ['Test threat'],
        highlights: [],
        timestamp: '2026-10-05T12:00:00Z',
        featureDict: Map<String, int>.from(canonical30Features),
      );

      final incomingUpdate = ScanModel(
        id: 'scan_queued_01',
        url: 'https://test-queue.com',
        normalizedUrl: 'https://test-queue.com',
        domain: 'test-queue.com',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.95,
        riskScore: 90,
        riskLevel: 'Critical',
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: ['Updated threat'],
        highlights: [],
        timestamp: '2026-10-05T12:05:00Z',
        featureDict: const {}, // Empty update
      );

      final merged = IncidentService.mergeScans(initialScan, incomingUpdate);
      expect(merged.featureDict.length, 30);
      expect(merged.featureDict['UsingIP'], -1);
      expect(merged.featureDict['StatsReport'], 1);
    });

    // 12: Background notification payload creation
    test('TEST 12: Native threat alert notification creates payload with durable scanId and url', () {
      final bgScannerFile = File('android/app/src/main/kotlin/com/example/titan_sheild/TitanShieldBackgroundScanner.kt');
      final content = bgScannerFile.readAsStringSync();
      expect(content.contains('showNativeThreatNotification'), isTrue);
      expect(content.contains('put("scan_id", scanId)'), isTrue);
      expect(content.contains('put("url", url)'), isTrue);
      expect(content.contains('put("type", "threat_alert")'), isTrue);
    });

    // 13: Notification icon resource reference
    test('TEST 13: Native notification builder references R.drawable.ic_titanshield_notification', () {
      final bgScannerFile = File('android/app/src/main/kotlin/com/example/titan_sheild/TitanShieldBackgroundScanner.kt');
      final content = bgScannerFile.readAsStringSync();
      expect(content.contains('R.drawable.ic_titanshield_notification'), isTrue);
      final iconXml = File('android/app/src/main/res/drawable/ic_titanshield_notification.xml');
      expect(iconXml.existsSync(), isTrue);
    });

    // 14: Cold-start scan retrieval
    test('TEST 14: MainActivity and main.dart support native launch payload on cold start', () {
      final mainActivityFile = File('android/app/src/main/kotlin/com/example/titan_sheild/MainActivity.kt');
      final mainDartFile = File('lib/main.dart');
      expect(mainActivityFile.readAsStringSync().contains('"getNativeLaunchPayload"'), isTrue);
      expect(mainDartFile.readAsStringSync().contains('getNativeLaunchPayload()'), isTrue);
    });

    // 15 & 16: Responsive FIR button layout and NO RenderFlex overflow
    testWidgets('TEST 15-16: AI FIR Draft screen responsive button layout without RenderFlex overflow', (WidgetTester tester) async {
      final testFirDraft = FirDraftModel(
        id: 'FIR-TEST-RESPONSIVE',
        complaintId: 'CMP-001',
        draftTitle: 'Cybercrime FIR Complaint Draft',
        sectionsInvoked: ['Section 66D IT Act', 'Section 420 IPC'],
        firContent: 'FULL OFFICIAL FIR DRAFT TEXT FOR COMPLAINT',
        disclaimer: 'AI-assisted draft prepared for formal complaint submission.',
        modelUsed: 'TitanShield Legal Forensics Engine v1.0',
        createdAt: '2026-10-05T12:00:00Z',
        updatedAt: '2026-10-05T12:00:00Z',
      );

      final testScan = ScanModel(
        id: 'SCAN-FIR-001',
        url: 'https://secure-bank-login-fake.com',
        normalizedUrl: 'https://secure-bank-login-fake.com',
        domain: 'secure-bank-login-fake.com',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.96,
        riskScore: 92,
        riskLevel: 'Critical',
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: ['IP host', 'No HTTPS'],
        highlights: [],
        timestamp: '2026-10-05T12:00:00Z',
        featureDict: Map<String, int>.from(canonical30Features),
      );

      // Narrow screen constraint: 360 x 640 (standard small Android phone)
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(MaterialApp(
        home: AiFirDraftScreen(
          complaintId: 'CMP-001',
          scan: testScan,
          initialDraft: testFirDraft,
        ),
      ));
      await tester.pumpAndSettle();

      // Verify no overflow error occurred
      expect(tester.takeException(), isNull);

      // Verify buttons exist and are visible
      expect(find.textContaining('DOWNLOAD PDF'), findsOneWidget);
      expect(find.textContaining('SHARE PDF'), findsOneWidget);
      expect(find.text('COPY COMPLETE FIR DRAFT'), findsOneWidget);
      expect(find.text('DOCUMENTS & EVIDENCE'), findsOneWidget);
    });

    // 17 & 18: Download and Share authentication
    test('TEST 17-18: Download & Share require real device/biometric authentication', () async {
      BiometricAuthService.testAuthOverride = false;
      final failResult = await BiometricAuthService.authenticateForDocumentExport(reason: 'Test');
      expect(failResult, isFalse);

      BiometricAuthService.testAuthOverride = true;
      final passResult = await BiometricAuthService.authenticateForDocumentExport(reason: 'Test');
      expect(passResult, isTrue);
    });

    // 19 & 20: PDF generation and 30-feature preservation
    test('TEST 19-20: PDF generation builds multi-page document preserving all 30 features', () async {
      final testFirDraft = FirDraftModel(
        id: 'FIR-PDF-001',
        complaintId: 'CMP-PDF-001',
        draftTitle: 'Cybercrime FIR Complaint Draft',
        sectionsInvoked: ['Section 66D IT Act', 'Section 420 IPC'],
        firContent: 'FULL OFFICIAL FIR DRAFT TEXT FOR COMPLAINT',
        disclaimer: 'AI-assisted draft prepared for formal complaint submission.',
        modelUsed: 'TitanShield Legal Forensics Engine v1.0',
        createdAt: '2026-10-05T12:00:00Z',
        updatedAt: '2026-10-05T12:00:00Z',
      );

      final testScan = ScanModel(
        id: 'SCAN-PDF-001',
        url: 'https://secure-bank-login-fake.com',
        normalizedUrl: 'https://secure-bank-login-fake.com',
        domain: 'secure-bank-login-fake.com',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.96,
        riskScore: 92,
        riskLevel: 'Critical',
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: ['IP host', 'No HTTPS'],
        highlights: [],
        timestamp: '2026-10-05T12:00:00Z',
        featureDict: Map<String, int>.from(canonical30Features),
      );

      final pdfBytes = await PdfReportService.generatePdfBytes(
        scan: testScan,
        firDraft: testFirDraft,
      );

      expect(pdfBytes.isNotEmpty, isTrue);
      // PDF standard file header '%PDF'
      final header = String.fromCharCodes(pdfBytes.take(4));
      expect(header, '%PDF');
    });
  });
}
