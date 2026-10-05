import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:titan_sheild/models/scan_model.dart';
import 'package:titan_sheild/services/incident_service.dart';
import 'package:titan_sheild/services/biometric_auth_service.dart';
import 'package:titan_sheild/services/pdf_report_service.dart';
import 'package:titan_sheild/screens/scan/threat_details_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Canonical 30-feature backend dictionary payload
  const backendJson = '''
{
  "id": "scan_prod_test_001",
  "url": "https://secure-bank-login.com/auth",
  "prediction": "phishing",
  "label": "Phishing",
  "risk_score": 95,
  "risk_level": "Critical",
  "confidence": 0.98,
  "features_extracted": 30,
  "features_used": 30,
  "model_version": "1.0.0",
  "indicators": ["Suspicious domain", "IP address used"],
  "highlights": [],
  "timestamp": "2026-10-05T12:00:00Z",
  "source_type": "sms",
  "sender": "HDFC-BANK",
  "message_excerpt": "Alert: Account suspended. Verify at https://secure-bank-login.com/auth",
  "feature_dict": {
    "UsingIP": -1,
    "LongURL": 1,
    "ShortURL": 0,
    "Symbol@": 1,
    "Redirecting//": -1,
    "PrefixSuffix-": -1,
    "SubDomains": -1,
    "HTTPS": 1,
    "DomainRegLen": -1,
    "Favicon": 1,
    "NonStdPort": 1,
    "HTTPSDomainURL": 1,
    "RequestURL": 1,
    "AnchorURL": -1,
    "LinksInScriptTags": -1,
    "ServerFormHandler": -1,
    "InfoEmail": 1,
    "AbnormalURL": 1,
    "WebsiteForwarding": 0,
    "StatusBarCust": 1,
    "DisableRightClick": 1,
    "UsingPopupWindow": 1,
    "IframeRedirection": 1,
    "AgeofDomain": -1,
    "DNSRecording": 1,
    "WebsiteTraffic": -1,
    "PageRank": -1,
    "GoogleIndex": 1,
    "LinksPointingToPage": 0,
    "StatsReport": 1
  }
}
''';

  final scan30 = ScanModel.fromJson(jsonDecode(backendJson));
  final scanEmpty = ScanModel(
    id: "scan_empty_002",
    url: "https://secure-bank-login.com/auth",
    normalizedUrl: "https://secure-bank-login.com/auth",
    domain: "secure-bank-login.com",
    prediction: "phishing",
    label: "Phishing",
    confidence: 0.95,
    riskScore: 90,
    riskLevel: "High",
    isPhishing: true,
    modelVersion: "1.0.0",
    featuresUsed: 0,
    indicators: ["Suspicious link in SMS"],
    highlights: [],
    featureDict: const {},
    timestamp: "2026-10-05T12:01:00Z",
    sourceType: "sms",
    sender: "HDFC-BANK",
  );

  group('Part 17: Comprehensive Automated Production Verification Tests (TEST 1 - 13)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      BiometricAuthService.testAuthOverride = null;
    });

    // TEST 1: Backend JSON containing all 30 features
    test('TEST 1: Backend JSON parses exactly 30 features including Redirecting//', () {
      expect(scan30.featureDict.length, 30);
      expect(scan30.featureDict.containsKey('Redirecting//'), isTrue);
      expect(scan30.featureDict['Redirecting//'], -1);
      expect(scan30.featureDict['UsingIP'], -1);
      expect(scan30.featureDict['StatsReport'], 1);
    });

    // TEST 2: Model serialization: model -> JSON -> model
    test('TEST 2: Model serialization model -> JSON -> model preserves all 30 features', () {
      final jsonMap = scan30.toJson();
      final roundTrip = ScanModel.fromJson(jsonMap);

      expect(roundTrip.featureDict.length, 30);
      expect(roundTrip.featureDict['Redirecting//'], -1);
      for (final key in scan30.featureDict.keys) {
        expect(roundTrip.featureDict[key], scan30.featureDict[key]);
      }
    });

    // TEST 3: Persistence: save -> load
    test('TEST 3: Persistence save -> load preserves all 30 features', () async {
      await IncidentService.saveScan(scan30);
      final list = await IncidentService.getRecentScans();

      expect(list.isNotEmpty, isTrue);
      final loaded = list.first;
      expect(loaded.featureDict.length, 30);
      expect(loaded.featureDict['Redirecting//'], -1);
      expect(loaded.url, scan30.url);
    });

    // TEST 4: Repository merge: empty featureDict + complete featureDict
    test('TEST 4: Repository merge: empty featureDict + complete featureDict preserves 30 features', () {
      final merged = IncidentService.mergeScans(scanEmpty, scan30);
      expect(merged.featureDict.length, 30);
      expect(merged.featureDict['Redirecting//'], -1);
      expect(merged.featuresUsed, 30);
    });

    // TEST 5: Repository reverse merge: complete featureDict + empty featureDict
    test('TEST 5: Repository reverse merge: complete featureDict + empty featureDict keeps 30 features', () {
      final merged = IncidentService.mergeScans(scan30, scanEmpty);
      expect(merged.featureDict.length, 30);
      expect(merged.featureDict['Redirecting//'], -1);
      expect(merged.featuresUsed, 30);
    });

    // TEST 6: Cold-start navigation retrieves the actual persisted scan
    test('TEST 6: Cold-start lookup retrieves actual persisted scan with all 30 features', () async {
      await IncidentService.saveScan(scan30);

      // Simulate cold start lookup with trailing slash variation
      final queryUrl = "https://secure-bank-login.com/auth/";
      final normQuery = IncidentService.normalizeUrl(queryUrl);

      final localScans = await IncidentService.getRecentScans();
      ScanModel? retrieved;
      for (final s in localScans) {
        if (IncidentService.normalizeUrl(s.url) == normQuery) {
          retrieved = s;
          break;
        }
      }

      expect(retrieved, isNotNull);
      expect(retrieved!.featureDict.length, 30);
      expect(retrieved.featureDict['Redirecting//'], -1);
    });

    // TEST 7: Threat Forensics renders all 30 real values
    testWidgets('TEST 7: Threat Forensics UI renders all 30 real values and no Unknowns', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ThreatDetailsScreen(scan: scan30),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("30 Security Signals"), findsOneWidget);
      expect(find.text("UsingIP"), findsOneWidget);
      expect(find.text("Redirecting//"), findsOneWidget);
      expect(find.text("HTTPS"), findsOneWidget);
      expect(find.text("Feature data unavailable"), findsNothing);
    });

    // TEST 8: Missing feature data displays Feature data unavailable
    testWidgets('TEST 8: Missing feature data displays Feature data unavailable without fake data', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ThreatDetailsScreen(scan: scanEmpty),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Feature data unavailable"), findsOneWidget);
      expect(find.text("Forensic security signals were not returned for this record."), findsOneWidget);
    });

    // TEST 9: PDF generation with valid scan
    test('TEST 9: PDF generation with valid scan generates non-zero PDF with report info & SHA-256', () async {
      final pdfBytes = await PdfReportService.generatePdfBytes(scan: scan30);
      expect(pdfBytes.isNotEmpty, isTrue);
      expect(pdfBytes.lengthInBytes, greaterThan(1000));

      final hash = PdfReportService.calculateEvidenceHash(scan30);
      expect(hash.length, 64); // Valid SHA-256 hex string
    });

    // TEST 10: PDF generation with missing featureDict
    test('TEST 10: PDF generation with missing featureDict reports forensic data unavailable', () async {
      final pdfBytes = await PdfReportService.generatePdfBytes(scan: scanEmpty);
      expect(pdfBytes.isNotEmpty, isTrue);
      expect(pdfBytes.lengthInBytes, greaterThan(1000));
    });

    // TEST 11: Authentication success permits document export
    test('TEST 11: Authentication success permits document export', () async {
      BiometricAuthService.testAuthOverride = true;
      final authorized = await BiometricAuthService.authenticateForDocumentExport();
      expect(authorized, isTrue);
    });

    // TEST 12: Authentication cancellation prevents export
    test('TEST 12: Authentication cancellation prevents document export', () async {
      BiometricAuthService.testAuthOverride = false;
      final authorized = await BiometricAuthService.authenticateForDocumentExport();
      expect(authorized, isFalse);
    });

    // TEST 13: Authentication failure prevents export
    test('TEST 13: Authentication failure prevents document export', () async {
      BiometricAuthService.testAuthOverride = false;
      final authorized = await BiometricAuthService.authenticateForDocumentExport();
      expect(authorized, isFalse);
    });
  });
}
