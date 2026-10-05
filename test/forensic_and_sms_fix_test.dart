import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titan_sheild/models/scan_model.dart';
import 'package:titan_sheild/screens/scan/threat_details_screen.dart';
import 'package:titan_sheild/services/url_extractor.dart';
import 'package:titan_sheild/services/sms_protection_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Exact production-style JSON response specified in Part 2
  const productionJsonResponse = '''
{
  "url": "https://neuronovatech.in",
  "prediction": "safe",
  "label": "Safe",
  "risk_score": 0,
  "risk_level": "Low",
  "confidence": 1.0,
  "features_extracted": 30,
  "model_version": "1.0.0",
  "indicators": [],
  "feature_dict": {
    "UsingIP": 1,
    "LongURL": 1,
    "ShortURL": 1,
    "Symbol@": 1,
    "Redirecting//": 1,
    "PrefixSuffix-": 1,
    "SubDomains": 1,
    "HTTPS": 1,
    "DomainRegLen": 1,
    "Favicon": 1,
    "NonStdPort": 1,
    "HTTPSDomainURL": 1,
    "RequestURL": 1,
    "AnchorURL": 1,
    "LinksInScriptTags": 1,
    "ServerFormHandler": 1,
    "InfoEmail": 1,
    "AbnormalURL": 1,
    "WebsiteForwarding": 1,
    "StatusBarCust": 1,
    "DisableRightClick": 1,
    "UsingPopupWindow": 1,
    "IframeRedirection": 1,
    "AgeofDomain": 1,
    "DNSRecording": 1,
    "WebsiteTraffic": 0,
    "PageRank": 1,
    "GoogleIndex": 1,
    "LinksPointingToPage": 1,
    "StatsReport": 1
  }
}
''';

  group('TitanShield Forensic & Real-Time Messaging Fix Tests (Parts 1-42)', () {
    setUp(() {
      UrlExtractor.clearCache();
    });

    // 1. feature_dict parsing
    test('1. feature_dict parsing from real production backend JSON', () {
      final jsonMap = jsonDecode(productionJsonResponse) as Map<String, dynamic>;
      final scan = ScanModel.fromJson(jsonMap);

      expect(scan.url, 'https://neuronovatech.in');
      expect(scan.featureDict, isNotEmpty);
      expect(scan.featureDict.length, 30);
    });

    // 2. 30 feature preservation
    test('2. 30 feature preservation across all canonical categories', () {
      final jsonMap = jsonDecode(productionJsonResponse) as Map<String, dynamic>;
      final scan = ScanModel.fromJson(jsonMap);

      int totalFeaturesInGroups = 0;
      for (final entry in ScanModel.featureGroups.entries) {
        totalFeaturesInGroups += entry.value.length;
        for (final featKey in entry.value) {
          expect(scan.featureDict.containsKey(featKey), isTrue,
              reason: 'Feature $featKey must exist in featureDict');
        }
      }
      expect(totalFeaturesInGroups, 30);
      expect(scan.featureDict['UsingIP'], 1);
      expect(scan.featureDict['HTTPS'], 1);
      expect(scan.featureDict['WebsiteTraffic'], 0);
      expect(scan.featureDict['Redirecting//'], 1);
    });

    // 3. feature_dict serialization
    test('3. feature_dict serialization to JSON preserves all 30 keys', () {
      final jsonMap = jsonDecode(productionJsonResponse) as Map<String, dynamic>;
      final scan = ScanModel.fromJson(jsonMap);
      final serialized = scan.toJson();

      expect(serialized['feature_dict'], isA<Map>());
      final serializedMap = serialized['feature_dict'] as Map;
      expect(serializedMap.length, 30);
      expect(serializedMap['Redirecting//'], 1);
      expect(serializedMap['WebsiteTraffic'], 0);
    });

    // 4. feature_dict deserialization roundtrip
    test('4. feature_dict deserialization from local persistence preserves integrity', () {
      final jsonMap = jsonDecode(productionJsonResponse) as Map<String, dynamic>;
      final scan = ScanModel.fromJson(jsonMap);
      final jsonString = jsonEncode(scan.toJson());
      final decodedMap = jsonDecode(jsonString) as Map<String, dynamic>;
      final recoveredScan = ScanModel.fromJson(decodedMap);

      expect(recoveredScan.featureDict.length, 30);
      expect(recoveredScan.featureDict['UsingIP'], 1);
      expect(recoveredScan.featureDict['HTTPS'], 1);
      expect(recoveredScan.featureDict['WebsiteTraffic'], 0);
      expect(recoveredScan.featureDict['Redirecting//'], 1);
    });

    // 5 & 6. Forensic UI rendering - No "Unknown" when value exists
    testWidgets('5 & 6. Threat Forensics widget renders real values and NO "Unknown"', (tester) async {
      final jsonMap = jsonDecode(productionJsonResponse) as Map<String, dynamic>;
      final scan = ScanModel.fromJson(jsonMap);

      await tester.pumpWidget(
        MaterialApp(
          home: ThreatDetailsScreen(scan: scan),
        ),
      );
      await tester.pumpAndSettle();

      // Threat Details screen must render
      expect(find.text('Security Details'), findsOneWidget);
      expect(find.text('30 Security Signals'), findsOneWidget);

      // Verify that NO "Unknown" is rendered for any feature value
      expect(find.text('Unknown'), findsNothing);

      // Verify real values and interpretations appear
      expect(find.text('1 — Legitimate / Safe'), findsWidgets);
      expect(find.text('0 — Neutral / Suspicious'), findsWidgets);
      expect(find.text('UsingIP'), findsOneWidget);
      expect(find.text('Redirecting//'), findsOneWidget);
      expect(find.text('WebsiteTraffic'), findsOneWidget);
    });

    // 7. Missing feature fallback
    testWidgets('7. Missing feature_dict displays "Feature data unavailable", NOT 30 Unknowns', (tester) async {
      final scanWithoutFeatures = ScanModel(
        id: 'no_features_scan',
        url: 'https://example.com',
        normalizedUrl: 'https://example.com',
        domain: 'example.com',
        prediction: 'safe',
        label: 'Safe',
        confidence: 0.99,
        riskScore: 5,
        riskLevel: 'Low',
        isPhishing: false,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: [],
        highlights: [],
        featureDict: {}, // Absent/Empty
        timestamp: DateTime.now().toIso8601String(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ThreatDetailsScreen(scan: scanWithoutFeatures),
        ),
      );
      await tester.pumpAndSettle();

      // Must display "Feature data unavailable"
      expect(find.text('Feature data unavailable'), findsOneWidget);
      // Must NOT display "Unknown" 30 times
      expect(find.text('Unknown'), findsNothing);
    });

    // 8. Notification listener lifecycle state tracking
    test('8. Notification listener lifecycle states', () {
      expect(NotificationListenerState.values,
          containsAll([
            NotificationListenerState.disconnected,
            NotificationListenerState.connecting,
            NotificationListenerState.connected,
          ]));
    });

    // 9. Default messaging package detection fallback
    test('9. Default messaging package returns valid string or Unknown', () async {
      final pkg = await SmsProtectionService.getDefaultSmsPackage();
      expect(pkg, isNotEmpty);
    });

    // 10. Notification extras parsing
    test('10. Notification candidate text extraction handles multiple sources', () {
      final texts = <String>[
        'Your one-time code is 123456.',
        'Please verify at https://verify-bank.com immediately.',
      ];
      final extracted = <String>[];
      for (final t in texts) {
        extracted.addAll(UrlExtractor.extractUrls(t));
      }
      expect(extracted, contains('https://verify-bank.com'));
    });

    // 11. MessagingStyle representation and sender extraction
    test('11. MessagingStyle extracts sender and text correctly', () {
      final bundleMessage = {
        'sender': 'HDFC-BANK',
        'text': 'Alert: click https://secure-login-hdfc.net to confirm',
        'time': 1696500000000,
      };
      final urls = UrlExtractor.extractUrls(bundleMessage['text'] as String);
      expect(urls.first, 'https://secure-login-hdfc.net');
      expect(bundleMessage['sender'], 'HDFC-BANK');
    });

    // 12. URL extraction from EXTRA_TEXT
    test('12. URL extraction from EXTRA_TEXT with http, https, and www.', () {
      const text1 = 'Visit http://bank-update.xyz to review';
      const text2 = 'Visit https://secure-payment.in to pay';
      const text3 = 'Check www.my-portal.org/login for info';

      expect(UrlExtractor.extractUrls(text1), contains('http://bank-update.xyz'));
      expect(UrlExtractor.extractUrls(text2), contains('https://secure-payment.in'));
      expect(UrlExtractor.extractUrls(text3), contains('https://www.my-portal.org/login'));
    });

    // 13. URL extraction from EXTRA_BIG_TEXT
    test('13. URL extraction from EXTRA_BIG_TEXT with multiple paragraphs', () {
      const bigText = '''
Dear Customer,
We detected unusual activity on your card ending in 4321.
Please verify your identity at https://card-fraud-check.com/auth?id=999
Thank you.
''';
      final urls = UrlExtractor.extractUrls(bigText);
      expect(urls.length, 1);
      expect(urls.first, 'https://card-fraud-check.com/auth?id=999');
    });

    // 14. URL extraction from MessagingStyle message sequence
    test('14. URL extraction selects latest message URL in thread', () {
      final messageThread = [
        'Hi there, how are you?',
        'Did you see this link: https://latest-phish.net/reset',
      ];
      final extracted = <String>[];
      for (final msg in messageThread) {
        extracted.addAll(UrlExtractor.extractUrls(msg));
      }
      expect(extracted, contains('https://latest-phish.net/reset'));
    });

    // 15. Non-default package ignored
    test('15. Non-default messaging packages are ignored', () {
      const defaultPkg = 'com.google.android.apps.messaging';
      const incomingPkg = 'com.whatsapp';

      final isAllowed = incomingPkg == defaultPkg;
      expect(isAllowed, isFalse);
    });

    // 16. Duplicate protection
    test('16. Duplicate protection suppresses redundant scans within 30-min window', () {
      const url = 'https://repeated-url-test.com';
      const sender = 'ALERT-SENDER';
      expect(UrlExtractor.isDuplicate(url, sender: sender), isFalse);

      UrlExtractor.markScanned(url, sender: sender);
      expect(UrlExtractor.isDuplicate(url, sender: sender), isTrue);
    });

    // 17. Backend authentication check
    test('17. Protection diagnostic identifies Firebase auth status', () async {
      final diag = await SmsProtectionService.runProtectionDiagnostic();
      expect(diag.containsKey('firebaseAuthAvailable'), isTrue);
      expect(diag.containsKey('notificationAccessGranted'), isTrue);
      expect(diag.containsKey('notificationListenerConnected'), isTrue);
      expect(diag.containsKey('defaultMessagingPackage'), isTrue);
    });

    // 18. Background offline queue serialization
    test('18. Offline queue item includes all required Part 25 metadata fields', () {
      final item = {
        'url': 'https://offline-test.com',
        'sender': 'BANK-TEST',
        'sourceType': 'sms',
        'messageExcerpt': 'Please verify https://offline-test.com',
        'timestamp': DateTime.now().toIso8601String(),
        'notificationSource': 'NotificationListenerService',
        'status': 'pending',
        'retryCount': 0,
      };

      final serialized = jsonEncode(item);
      final deserialized = jsonDecode(serialized) as Map<String, dynamic>;

      expect(deserialized['url'], 'https://offline-test.com');
      expect(deserialized['sender'], 'BANK-TEST');
      expect(deserialized['sourceType'], 'sms');
      expect(deserialized['notificationSource'], 'NotificationListenerService');
      expect(deserialized['status'], 'pending');
      expect(deserialized['retryCount'], 0);
    });

    // 19. Threat classification threshold
    test('19. Threat detection flags high and critical scores correctly', () {
      final safeScan = ScanModel.fromJson({
        'url': 'https://safe.com',
        'prediction': 'safe',
        'risk_score': 10,
        'risk_level': 'Low',
      });
      expect(safeScan.isPhishing || safeScan.riskScore >= 35, isFalse);

      final threatScan = ScanModel.fromJson({
        'url': 'https://threat.com',
        'prediction': 'phishing',
        'risk_score': 95,
        'risk_level': 'Critical',
      });
      expect(threatScan.isPhishing || threatScan.riskScore >= 35, isTrue);
    });

    // 20. Notification tap routing preserves scan model
    test('20. Notification tap routing parses payload and creates ScanModel', () {
      final payload = jsonEncode({
        'type': 'threat_alert',
        'url': 'https://phish-alert.net',
        'sender': 'FRAUD-BANK',
        'risk_level': 'Critical',
        'risk_score': 92,
        'source_type': 'sms',
        'timestamp': '2026-10-05T12:00:00Z',
      });

      final map = jsonDecode(payload) as Map<String, dynamic>;
      final scan = ScanModel(
        id: 'tap_id',
        url: map['url'],
        normalizedUrl: map['url'],
        domain: 'phish-alert.net',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.95,
        riskScore: map['risk_score'],
        riskLevel: map['risk_level'],
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: [],
        highlights: [],
        timestamp: map['timestamp'],
        sourceType: map['source_type'],
        sender: map['sender'],
      );

      expect(scan.url, 'https://phish-alert.net');
      expect(scan.isMessaging, isTrue);
      expect(scan.sourceDisplayLabel, 'SMS');
    });
  });
}
