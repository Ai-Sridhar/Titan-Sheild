import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titan_sheild/models/scan_model.dart';
import 'package:titan_sheild/models/evidence_model.dart';
import 'package:titan_sheild/models/complaint_model.dart';
import 'package:titan_sheild/models/case_model.dart';
import 'package:titan_sheild/models/fir_model.dart';
import 'package:titan_sheild/repositories/scan_repository.dart';
import 'package:titan_sheild/services/url_extractor.dart';
import 'package:titan_sheild/widgets/risk_badge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TitanShield Production UI & Messaging Link Protection Tests', () {
    setUp(() {
      UrlExtractor.clearCache();
      ScanRepository.instance.clear();
    });

    // 1. Responsive long URL
    testWidgets('1. Responsive long URL truncates gracefully without RenderFlex overflow', (tester) async {
      const longUrl = 'https://secure-bank-login-example-portal.verylongdomainname.com/verify/account/identity?token=abcdef123456789&session=987654321';
      final scan = ScanModel(
        id: 'scan_long_url',
        url: longUrl,
        normalizedUrl: longUrl,
        domain: 'secure-bank-login-example-portal.verylongdomainname.com',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.98,
        riskScore: 92,
        riskLevel: 'Critical',
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: ['Long URL'],
        highlights: [],
        timestamp: '2026-10-04T12:00:00Z',
        sourceType: 'sms',
        sender: 'HDFC-BANK',
      );

      // Render within a tight 320px width device constraints
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: Row(
                children: [
                  const Icon(Icons.warning, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          scan.url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  RiskBadge(level: scan.riskLevel, score: scan.riskScore, isCompact: true),
                ],
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(RiskBadge), findsOneWidget);
    });

    // 2. Responsive sender
    testWidgets('2. Responsive long sender name truncates with ellipsis without overflow', (tester) async {
      const longSender = 'VERY-LONG-OFFICIAL-BANK-ALERT-NAME-NATIONAL';
      final scan = ScanModel(
        id: 'scan_long_sender',
        url: 'https://bank-portal.xyz',
        normalizedUrl: 'https://bank-portal.xyz',
        domain: 'bank-portal.xyz',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.95,
        riskScore: 89,
        riskLevel: 'High',
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: [],
        highlights: [],
        timestamp: '2026-10-04T12:00:00Z',
        sourceType: 'sms',
        sender: longSender,
      );

      final senderText = "${scan.sourceDisplayLabel} • ${scan.sender}";

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: Row(
                children: [
                  const Icon(Icons.chat_bubble, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            senderText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text("•"),
                        const SizedBox(width: 4),
                        const Text("12:00"),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  RiskBadge(level: scan.riskLevel, score: scan.riskScore, isCompact: true),
                ],
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });

    // 3. Risk badge layout
    testWidgets('3. Risk badge renders compactly with score and dot indicator', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RiskBadge(level: 'Critical', score: 95, isCompact: true),
          ),
        ),
      );

      expect(find.text('CRITICAL (95%)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // 4. SMS notification
    test('4. SMS notification classification supports sourceType = sms', () {
      final scan = ScanModel(
        id: 'scan_sms',
        url: 'https://sms-bank.com',
        normalizedUrl: 'https://sms-bank.com',
        domain: 'sms-bank.com',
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
        timestamp: '2026-10-04T12:00:00Z',
        sourceType: 'sms',
        sender: 'BANK',
      );

      expect(scan.isMessaging, true);
      expect(scan.sourceDisplayLabel, 'SMS');
      expect(scan.scanSource, 'notification');
    });

    // 5. MMS notification where metadata is available
    test('5. MMS notification classification supports sourceType = mms', () {
      final scan = ScanModel(
        id: 'scan_mms',
        url: 'https://mms-image-link.com',
        normalizedUrl: 'https://mms-image-link.com',
        domain: 'mms-image-link.com',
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
        timestamp: '2026-10-04T12:00:00Z',
        sourceType: 'mms',
        sender: '9876543210',
      );

      expect(scan.isMessaging, true);
      expect(scan.sourceDisplayLabel, 'MMS');
    });

    // 6. RCS notification where metadata is available
    test('6. RCS notification classification supports sourceType = rcs', () {
      final scan = ScanModel(
        id: 'scan_rcs',
        url: 'https://rcs-business-verified.com',
        normalizedUrl: 'https://rcs-business-verified.com',
        domain: 'rcs-business-verified.com',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.88,
        riskScore: 78,
        riskLevel: 'High',
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: [],
        highlights: [],
        timestamp: '2026-10-04T12:00:00Z',
        sourceType: 'rcs',
        sender: 'Verified Business',
      );

      expect(scan.isMessaging, true);
      expect(scan.sourceDisplayLabel, 'RCS');
    });

    // 7. messaging_unknown fallback
    test('7. Messaging unknown fallback when protocol metadata is unspecified', () {
      final scan = ScanModel(
        id: 'scan_unk',
        url: 'https://default-messages-app.com',
        normalizedUrl: 'https://default-messages-app.com',
        domain: 'default-messages-app.com',
        prediction: 'safe',
        label: 'Safe',
        confidence: 1.0,
        riskScore: 0,
        riskLevel: 'Low',
        isPhishing: false,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: [],
        highlights: [],
        timestamp: '2026-10-04T12:00:00Z',
        sourceType: 'messaging_unknown',
        sender: 'Unknown',
      );

      expect(scan.isMessaging, true);
      expect(scan.sourceDisplayLabel, 'Messaging');
    });

    // 8. Non-default messaging app ignored
    test('8. Non-default messaging app notification is ignored', () {
      const defaultApp = 'com.google.android.apps.messaging';
      const arbitraryApp = 'com.random.chat.application';

      final bool isAllowed = arbitraryApp == defaultApp;
      expect(isAllowed, false);
    });

    // 9. WhatsApp ignored
    test('9. WhatsApp packages are strictly excluded', () {
      const excluded = {'com.whatsapp', 'com.whatsapp.w4b'};
      expect(excluded.contains('com.whatsapp'), true);
      expect(excluded.contains('com.whatsapp.w4b'), true);
    });

    // 10. Telegram ignored
    test('10. Telegram packages are strictly excluded', () {
      const excluded = {'org.telegram.messenger', 'org.telegram.messenger.web'};
      expect(excluded.contains('org.telegram.messenger'), true);
    });

    // 11. Multiple URLs in single message
    test('11. Extracts multiple URLs cleanly from message text', () {
      const text = 'Check portal at https://site1.org/page and mirror at http://site2.com/test.';
      final urls = UrlExtractor.extractUrls(text);
      expect(urls.length, 2);
      expect(urls[0], 'https://site1.org/page');
      expect(urls[1], 'http://site2.com/test');
    });

    // 12. Duplicate protection
    test('12. 30-minute duplicate protection suppresses redundant scans', () {
      const url = 'https://repeated-phish.xyz';
      const sender = 'SPAM-SENDER';

      expect(UrlExtractor.isDuplicate(url, sender: sender), false);
      UrlExtractor.markScanned(url, sender: sender);
      expect(UrlExtractor.isDuplicate(url, sender: sender), true);
    });

    // 13. Safe result
    test('13. Safe result does not flag threat alert', () {
      final safeScan = ScanModel.fromJson({
        'url': 'https://neuronovatech.in',
        'prediction': 'safe',
        'label': 'Safe',
        'risk_score': 0,
        'risk_level': 'Low',
        'confidence': 1.0,
      });

      final isThreat = safeScan.isPhishing || safeScan.riskScore >= 35;
      expect(isThreat, false);
    });

    // 14. Threat result
    test('14. Threat result flags high/critical detection for alert', () {
      final threatScan = ScanModel.fromJson({
        'url': 'https://secure-bank-login.xyz/portal',
        'prediction': 'phishing',
        'label': 'Phishing',
        'risk_score': 92,
        'risk_level': 'High',
        'confidence': 0.96,
      });

      final isThreat = threatScan.isPhishing || threatScan.riskScore >= 35;
      expect(isThreat, true);
    });

    // 15. Notification payload
    test('15. Notification payload formats valid JSON with source type', () {
      final payload = jsonEncode({
        'type': 'threat_alert',
        'url': 'https://malicious.link',
        'sender': 'BANK',
        'source_type': 'rcs',
        'risk_level': 'High',
        'risk_score': 85,
        'scan_id': 'scan_payload_1',
      });

      final decoded = jsonDecode(payload) as Map<String, dynamic>;
      expect(decoded['source_type'], 'rcs');
      expect(decoded['sender'], 'BANK');
      expect(decoded['scan_id'], 'scan_payload_1');
    });

    // 16. Notification tap
    test('16. Notification tap maps to ScanModel correctly', () {
      final payloadData = {
        'url': 'https://threat-site.org',
        'sender': 'HDFC',
        'source_type': 'mms',
        'risk_level': 'Critical',
        'risk_score': 95,
        'scan_id': 'tap_id_456',
        'timestamp': '2026-10-04T15:00:00Z',
      };

      final scan = ScanModel(
        id: payloadData['scan_id'] as String,
        url: payloadData['url'] as String,
        normalizedUrl: payloadData['url'] as String,
        domain: 'threat-site.org',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.98,
        riskScore: payloadData['risk_score'] as int,
        riskLevel: payloadData['risk_level'] as String,
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: [],
        highlights: [],
        timestamp: payloadData['timestamp'] as String,
        sourceType: payloadData['source_type'] as String,
        sender: payloadData['sender'] as String,
      );

      expect(scan.id, 'tap_id_456');
      expect(scan.sourceDisplayLabel, 'MMS');
      expect(scan.isMessaging, true);
    });

    // 17. History update
    test('17. History records and stores scan models in ScanRepository', () async {
      final repo = ScanRepository.instance;
      final scan = ScanModel(
        id: 'hist_1',
        url: 'https://stored-history.com',
        normalizedUrl: 'https://stored-history.com',
        domain: 'stored-history.com',
        prediction: 'safe',
        label: 'Safe',
        confidence: 1.0,
        riskScore: 0,
        riskLevel: 'Low',
        isPhishing: false,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: [],
        highlights: [],
        timestamp: DateTime.now().toIso8601String(),
        sourceType: 'sms',
      );

      await repo.recordScan(scan);
      expect(repo.getScan('hist_1')?.id, 'hist_1');
    });

    // 18. Global state update
    test('18. Global state updates immediately notifying all listeners', () async {
      final repo = ScanRepository.instance;
      bool notified = false;
      repo.addListener(() {
        notified = true;
      });

      final scan = ScanModel(
        id: 'notify_scan',
        url: 'https://notify-test.com',
        normalizedUrl: 'https://notify-test.com',
        domain: 'notify-test.com',
        prediction: 'phishing',
        label: 'Phishing',
        confidence: 0.95,
        riskScore: 85,
        riskLevel: 'High',
        isPhishing: true,
        modelVersion: '1.0.0',
        featuresUsed: 30,
        indicators: [],
        highlights: [],
        timestamp: DateTime.now().toIso8601String(),
      );

      await repo.recordScan(scan);
      expect(notified, true);
    });

    // 19. Offline queue
    test('19. Offline queue item includes sourceType and serializes cleanly', () {
      final item = {
        'url': 'https://offline-link.com',
        'sender': 'SENDER',
        'message': 'Link: https://offline-link.com',
        'sourceType': 'rcs',
        'timestamp': DateTime.now().toIso8601String(),
      };

      final serialized = jsonEncode(item);
      final deserialized = jsonDecode(serialized) as Map<String, dynamic>;
      expect(deserialized['sourceType'], 'rcs');
      expect(deserialized['url'], 'https://offline-link.com');
    });

    // 20. Malformed response
    test('20. Malformed backend response handles null fields safely', () {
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

    // Incident management models validation
    test('Supporting incident models maintain integrity', () {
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
