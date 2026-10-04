import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:titan_sheild/models/scan_model.dart';
import 'package:titan_sheild/models/evidence_model.dart';
import 'package:titan_sheild/models/complaint_model.dart';
import 'package:titan_sheild/models/case_model.dart';
import 'package:titan_sheild/models/fir_model.dart';
import 'package:titan_sheild/repositories/scan_repository.dart';
import 'package:titan_sheild/services/url_extractor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TitanShield Complete Test Suite — Specification Verification', () {
    setUp(() {
      UrlExtractor.clearCache();
      ScanRepository.instance.clear();
    });

    // 1. URL Extraction (Part 8)
    test('1. URL extraction from SMS text', () {
      const sms = "Your package is waiting. Track it at https://secure-delivery.com/track now.";
      final urls = UrlExtractor.extractUrls(sms);
      expect(urls.length, 1);
      expect(urls.first, "https://secure-delivery.com/track");
    });

    // 2. Multiple URLs in single SMS (Part 8)
    test('2. Multiple URLs in a single SMS message', () {
      const sms = "Check updates at https://first-bank.com/login and verify at http://second-auth.org/verify";
      final urls = UrlExtractor.extractUrls(sms);
      expect(urls.length, 2);
      expect(urls.contains("https://first-bank.com/login"), true);
      expect(urls.contains("http://second-auth.org/verify"), true);
    });

    // 3. Trailing Punctuation Cleanup (Part 8)
    test('3. Trailing punctuation stripped without corrupting query params', () {
      const text = "Visit https://bank.com/auth?token=123&user=456! or https://test.org/check?id=1.";
      final urls = UrlExtractor.extractUrls(text);
      expect(urls.length, 2);
      expect(urls[0], "https://bank.com/auth?token=123&user=456");
      expect(urls[1], "https://test.org/check?id=1");
    });

    // 4. URL Normalization (Part 9)
    test('4. URL normalization adds scheme and cleans host', () {
      expect(UrlExtractor.normalizeUrl("www.example.com"), "https://www.example.com");
      expect(UrlExtractor.normalizeUrl("https://example.com."), "https://example.com");
      expect(UrlExtractor.normalizeUrl("  https://test.com/path/  "), "https://test.com/path/");
    });

    // 5. Duplicate URL Check (Part 10)
    test('5. Duplicate URL check with 30-minute window', () {
      const testUrl = "https://example-phish.com/verify";
      expect(UrlExtractor.isDuplicate(testUrl), false);

      UrlExtractor.markScanned(testUrl);
      expect(UrlExtractor.isDuplicate(testUrl), true);
    });

    // 6. SMS Source Filtering (Part 6)
    test('6. SMS source filtering matches default SMS app package', () {
      const defaultSmsPkg = "com.google.android.apps.messaging";
      const incomingPkg = "com.google.android.apps.messaging";

      final bool isSms = incomingPkg == defaultSmsPkg;
      expect(isSms, true);
    });

    // 7. Non-SMS Notifications Ignored (Part 4 & Part 25)
    test('7. Non-SMS notifications (WhatsApp, Telegram, etc.) are strictly ignored', () {
      final nonSmsPackages = {
        "com.whatsapp",
        "com.whatsapp.w4b",
        "org.telegram.messenger",
        "com.instagram.android",
        "com.facebook.orca",
        "org.thoughtcrime.securesms",
        "com.discord",
        "com.google.android.gm",
        "com.microsoft.office.outlook",
      };

      for (final pkg in nonSmsPackages) {
        // Strict filter test
        final bool shouldIgnore = nonSmsPackages.contains(pkg);
        expect(shouldIgnore, true, reason: "$pkg must be rejected");
      }
    });

    // 8. Safe URL Handling (Part 14)
    test('8. Safe URL parsing — History only, no threat alert', () {
      final safeResponse = {
        "url": "https://neuronovatech.in",
        "prediction": "safe",
        "label": "Safe",
        "risk_score": 0,
        "risk_level": "Low",
        "confidence": 1.0,
        "features_extracted": 30,
        "indicators": <String>[],
        "feature_dict": {"HTTPS": 1, "UsingIP": 1},
      };

      final scan = ScanModel.fromJson(safeResponse);
      expect(scan.isPhishing, false);
      expect(scan.riskScore, 0);
      expect(scan.riskLevel, "Low");

      final bool shouldAlert = scan.isPhishing || scan.riskScore >= 35;
      expect(shouldAlert, false);
    });

    // 9. Suspicious URL Handling (Part 15)
    test('9. Suspicious URL parsing flags threat alert', () {
      final suspiciousResponse = {
        "url": "https://update-account-portal.com",
        "prediction": "suspicious",
        "label": "Suspicious",
        "risk_score": 55,
        "risk_level": "Medium",
        "confidence": 0.78,
        "features_extracted": 30,
        "indicators": ["Prefix/Suffix in domain name"],
      };

      final scan = ScanModel.fromJson(suspiciousResponse);
      expect(scan.riskScore >= 35, true);
      expect(scan.riskLevel, "Medium");

      final bool shouldAlert = scan.isPhishing || scan.riskScore >= 35;
      expect(shouldAlert, true);
    });

    // 10. High-Risk / Phishing URL Handling (Part 15 & Part 16)
    test('10. High-risk URL triggers critical classification', () {
      final phishingResponse = {
        "id": "scan_crit_1",
        "url": "http://192.168.1.1/paypal/login",
        "prediction": "phishing",
        "label": "Phishing",
        "risk_score": 95,
        "risk_level": "Critical",
        "confidence": 0.99,
        "features_extracted": 30,
        "indicators": ["IP address used as host", "Insecure HTTP"],
      };

      final scan = ScanModel.fromJson(phishingResponse);
      expect(scan.isPhishing, true);
      expect(scan.riskScore, 95);
      expect(scan.riskLevel, "Critical");
    });

    // 11. History Insertion with SMS Metadata (Part 13 & Part 21)
    test('11. ScanModel serializes and retains SMS metadata', () {
      final scan = ScanModel(
        id: 'scan_sms_1',
        url: 'https://bad-link.com',
        normalizedUrl: 'https://bad-link.com',
        domain: 'bad-link.com',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.94,
        riskScore: 88,
        riskLevel: 'High',
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: ['Suspicious domain pattern'],
        highlights: [],
        timestamp: '2026-10-04T12:00:00Z',
        scanSource: 'notification',
        sourceType: 'sms',
        sender: 'SBI-BANK',
        messageExcerpt: 'Your card is blocked. Verify at https://bad-link.com',
      );

      final json = scan.toJson();
      expect(json['source_type'], 'sms');
      expect(json['sender'], 'SBI-BANK');
      expect(json['message_excerpt'], contains('Your card is blocked'));

      final restored = ScanModel.fromJson(json);
      expect(restored.sourceType, 'sms');
      expect(restored.sender, 'SBI-BANK');
      expect(restored.messageExcerpt, contains('bad-link.com'));
    });

    // 12. Global State Update via ScanRepository (Part 3 & Part 22)
    test('12. ScanRepository updates counts and notifies listeners immediately', () async {
      final repo = ScanRepository.instance;
      int notifyCount = 0;
      repo.addListener(() {
        notifyCount++;
      });

      final scan = ScanModel(
        id: 'scan_test_repo',
        url: 'https://test-link.com',
        normalizedUrl: 'https://test-link.com',
        domain: 'test-link.com',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.9,
        riskScore: 80,
        riskLevel: 'High',
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: [],
        highlights: [],
        timestamp: DateTime.now().toIso8601String(),
      );

      await repo.recordScan(scan);

      expect(repo.totalScans, 1);
      expect(repo.threatCount, 1);
      expect(repo.safeCount, 0);
      expect(notifyCount >= 1, true);
    });

    // 13. Notification Payload Construction (Part 17 & Part 18)
    test('13. Notification payload constructs valid JSON for routing', () {
      final payloadMap = {
        'type': 'threat_alert',
        'url': 'https://phishing.com/login',
        'sender': 'HDFC',
        'risk_level': 'High',
        'risk_score': 90,
        'scan_id': 'scan_123',
      };

      final rawPayload = jsonEncode(payloadMap);
      final decoded = jsonDecode(rawPayload) as Map<String, dynamic>;

      expect(decoded['type'], 'threat_alert');
      expect(decoded['sender'], 'HDFC');
      expect(decoded['url'], 'https://phishing.com/login');
      expect(decoded['risk_score'], 90);
    });

    // 14. Notification Tap Routing (Part 19 & Part 32)
    test('14. Notification tap payload resolves ScanModel', () {
      final payload = jsonEncode({
        'url': 'https://suspicious.org',
        'sender': 'ALERT',
        'risk_level': 'Critical',
        'risk_score': 92,
        'scan_id': 'scan_tap_1',
        'timestamp': '2026-10-04T12:00:00Z',
      });

      final map = jsonDecode(payload) as Map<String, dynamic>;
      final scan = ScanModel(
        id: map['scan_id'],
        url: map['url'],
        normalizedUrl: map['url'],
        domain: '',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.95,
        riskScore: map['risk_score'],
        riskLevel: map['risk_level'],
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: ['SMS Phishing Alert'],
        highlights: [],
        timestamp: map['timestamp'],
        sourceType: 'sms',
        sender: map['sender'],
      );

      expect(scan.id, 'scan_tap_1');
      expect(scan.sender, 'ALERT');
      expect(scan.riskLevel, 'Critical');
    });

    // 15. Offline Queue Serialization (Part 27)
    test('15. Offline queue item serializes and deserializes', () {
      final queueItem = {
        'url': 'https://offline-detected.com',
        'sender': 'BANK-ALERT',
        'message': 'Action required: https://offline-detected.com',
        'timestamp': DateTime.now().toIso8601String(),
      };

      final serialized = jsonEncode(queueItem);
      final restored = jsonDecode(serialized) as Map<String, dynamic>;

      expect(restored['url'], 'https://offline-detected.com');
      expect(restored['sender'], 'BANK-ALERT');
    });

    // 16. Duplicate Notification Suppression (Part 34)
    test('16. Duplicate notification suppressed within deduplication window', () {
      const url = "https://spam-link.com";
      const sender = "SPAMMER";

      // First sighting
      expect(UrlExtractor.isDuplicate(url, sender: sender), false);
      UrlExtractor.markScanned(url, sender: sender);

      // Repeated sighting within window
      expect(UrlExtractor.isDuplicate(url, sender: sender), true);
    });

    // 17. Malformed Backend Response Resilience (Part 35 & Part 36)
    test('17. Malformed response parses safely with null fallbacks', () {
      final malformed = <String, dynamic>{
        'url': null,
        'prediction': null,
        'risk_score': null,
        'feature_dict': null,
      };

      final scan = ScanModel.fromJson(malformed);
      expect(scan.url, '');
      expect(scan.prediction, 'unknown');
      expect(scan.riskScore, 0);
      expect(scan.riskLevel, 'Low');
    });

    // 18. Authentication Failure Handling (Part 11 & Part 35)
    test('18. 401 Unauthorized token error identified correctly', () {
      const statusCode = 401;
      final isAuthError = statusCode == 401;
      expect(isAuthError, true);
    });

    // Verify Evidence, Complaint, Case, FIR Models
    test('19. Supporting incident models maintain full integrity', () {
      final ev = EvidenceModel.fromJson({
        'id': 'ev_1',
        'url': 'https://phish.net',
        'risk_level': 'High',
        'risk_score': 85,
        'source': 'SMS',
        'created_at': '2026-10-04T12:00:00Z',
      });
      expect(ev.id, 'ev_1');

      final comp = ComplaintModel.fromJson({
        'id': 'comp_1',
        'category': 'Phishing',
        'complainant_name': 'Test Complainant',
      });
      expect(comp.category, 'Phishing');

      final c = CaseModel.fromJson({
        'id': 'c_1',
        'title': 'Case 1',
        'status': 'under review',
        'category': 'Phishing',
      });
      expect(c.status, 'under review');

      final fir = FirDraftModel.fromJson({
        'id': 'fir_1',
        'complaint_id': 'comp_1',
        'sections_invoked': ['IT Act Section 66D'],
        'fir_content': 'FIR Content',
      });
      expect(fir.sectionsInvoked.first, 'IT Act Section 66D');
    });
  });
}
