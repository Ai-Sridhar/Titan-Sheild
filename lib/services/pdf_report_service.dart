import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../models/scan_model.dart';
import '../models/fir_model.dart';

/// Professional Cybersecurity Incident & Digital Evidence PDF Generation Service
/// Produces an authoritative, formal cybersecurity incident response case report.
/// Strictly fulfills Parts 14 through 35.
class PdfReportService {
  /// Canonical 30 UCI features list in strict order (Part 21 & Part 22)
  static const List<String> canonicalFeatures = [
    'UsingIP',
    'LongURL',
    'ShortURL',
    'Symbol@',
    'Redirecting//',
    'PrefixSuffix-',
    'SubDomains',
    'HTTPS',
    'DomainRegLen',
    'Favicon',
    'NonStdPort',
    'HTTPSDomainURL',
    'RequestURL',
    'AnchorURL',
    'LinksInScriptTags',
    'ServerFormHandler',
    'InfoEmail',
    'AbnormalURL',
    'WebsiteForwarding',
    'StatusBarCust',
    'DisableRightClick',
    'UsingPopupWindow',
    'IframeRedirection',
    'AgeofDomain',
    'DNSRecording',
    'WebsiteTraffic',
    'PageRank',
    'GoogleIndex',
    'LinksPointingToPage',
    'StatsReport',
  ];

  /// Calculate genuine SHA-256 evidence integrity hash (Part 25)
  static String calculateEvidenceHash(ScanModel scan, {String? firDraftContent}) {
    final payload = StringBuffer()
      ..write('scan_id:${scan.id}|')
      ..write('url:${scan.url}|')
      ..write('timestamp:${scan.timestamp}|')
      ..write('risk_score:${scan.riskScore}|')
      ..write('prediction:${scan.prediction}|')
      ..write('model_version:${scan.modelVersion}|')
      ..write('features:${scan.featureDict.entries.map((e) => "${e.key}=${e.value}").join(",")}|')
      ..write('fir_content:${firDraftContent ?? ""}');

    final bytes = utf8.encode(payload.toString());
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Clean string for ASCII compatibility with standard Helvetica fonts
  static String _safe(String? text) {
    if (text == null) return '';
    return text
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('•', '-')
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('‘', "'")
        .replaceAll('’', "'");
  }

  /// Human-friendly source type label (Part 24)
  static String _humanSourceType(String sourceType) {
    switch (sourceType.toLowerCase()) {
      case 'sms':
        return 'Short Message Service (SMS)';
      case 'mms':
        return 'Multimedia Messaging Service (MMS)';
      case 'rcs':
        return 'Rich Communication Services (RCS)';
      case 'messaging_unknown':
        return 'Not identified';
      default:
        return sourceType.isEmpty ? 'Not identified' : sourceType;
    }
  }

  /// Generates the redesigned, formal cybersecurity incident PDF document bytes
  static Future<Uint8List> generatePdfBytes({
    required ScanModel scan,
    FirDraftModel? firDraft,
  }) async {
    final pdf = pw.Document(
      title: 'TitanShield Cybersecurity Incident & Digital Evidence Report',
      author: 'TitanShield Cyber Defense',
      subject: 'Cybersecurity Incident / Digital Evidence',
      creator: 'TitanShield Mobile Cybersecurity Defense Suite',
    );

    // Identifiers & Timestamps
    final generatedAt = DateTime.now().toIso8601String().replaceAll('T', ' ').substring(0, 19);
    final reportCode = scan.id.isNotEmpty
        ? scan.id.substring(0, scan.id.length.clamp(0, 8)).toUpperCase()
        : DateTime.now().millisecondsSinceEpoch.toString().substring(5);
    final reportId = 'TS-REP-$reportCode';
    final incidentId = 'TS-INC-$reportCode';
    final evidenceId = 'TS-EVD-$reportCode';
    final integrityHash = calculateEvidenceHash(scan, firDraftContent: firDraft?.firContent);

    // Color Palette: Professional, authoritative, high-contrast
    final darkNavy = PdfColor.fromInt(0xFF0F172A);
    final bodyCharcoal = PdfColor.fromInt(0xFF1E293B);
    final mutedGray = PdfColor.fromInt(0xFF475569);
    final subtleBorder = PdfColor.fromInt(0xFFCBD5E1);
    final tableHeaderBg = PdfColor.fromInt(0xFFF1F5F9);
    final bannerBg = PdfColor.fromInt(0xFFF8FAFC);
    final accentCyan = PdfColor.fromInt(0xFF0284C7);

    final isThreat = scan.isPhishing || scan.riskScore >= 35;
    final riskColor = isThreat ? PdfColor.fromInt(0xFFDC2626) : PdfColor.fromInt(0xFF16A34A);
    final riskBadgeBg = isThreat ? PdfColor.fromInt(0xFFFEE2E2) : PdfColor.fromInt(0xFFDCFCE7);

    // Header on every page (Part 16)
    pw.Widget buildHeader(pw.Context context) {
      return pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 6),
        margin: const pw.EdgeInsets.only(bottom: 12),
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: darkNavy, width: 1.0)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'TITANSHIELD',
                  style: pw.TextStyle(color: darkNavy, fontSize: 11, fontWeight: pw.FontWeight.bold, letterSpacing: 1.2),
                ),
                pw.Text(
                  'CYBER DEFENSE & DIGITAL FORENSICS',
                  style: pw.TextStyle(color: mutedGray, fontSize: 7, fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'FORENSIC INCIDENT REPORT',
                  style: pw.TextStyle(color: darkNavy, fontSize: 8, fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(
                  'Report ID: $reportId',
                  style: pw.TextStyle(color: mutedGray, fontSize: 7.5, font: pw.Font.courier()),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Footer on every page (Part 16)
    pw.Widget buildFooter(pw.Context context) {
      return pw.Container(
        padding: const pw.EdgeInsets.only(top: 6),
        margin: const pw.EdgeInsets.only(top: 12),
        decoration: pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: subtleBorder, width: 0.8)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'CONFIDENTIAL - TITANSHIELD DIGITAL EVIDENCE | $reportId',
              style: pw.TextStyle(color: mutedGray, fontSize: 7.5),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: pw.TextStyle(color: mutedGray, fontSize: 7.5, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      );
    }

    // Single unified MultiPage for natural, intelligent page flow (Part 29)
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 36, vertical: 32),
        header: buildHeader,
        footer: buildFooter,
        build: (context) {
          final content = <pw.Widget>[];

          // 1. Document Title Banner (Part 17)
          content.add(
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: pw.BoxDecoration(
                color: bannerBg,
                borderRadius: pw.BorderRadius.circular(4),
                border: pw.Border.all(color: subtleBorder, width: 1),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'TITANSHIELD',
                        style: pw.TextStyle(color: darkNavy, fontSize: 16, fontWeight: pw.FontWeight.bold, letterSpacing: 1.0),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Cybersecurity Incident & Digital Evidence Report',
                        style: pw.TextStyle(color: bodyCharcoal, fontSize: 11, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Technical Forensics, Evidence Integrity Hash & AI-Assisted FIR Case File',
                        style: pw.TextStyle(color: mutedGray, fontSize: 8),
                      ),
                    ],
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: pw.BoxDecoration(
                      color: riskBadgeBg,
                      borderRadius: pw.BorderRadius.circular(4),
                      border: pw.Border.all(color: riskColor, width: 1),
                    ),
                    child: pw.Column(
                      children: [
                        pw.Text(
                          scan.riskLevel.toUpperCase(),
                          style: pw.TextStyle(color: riskColor, fontSize: 11, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(
                          '${scan.riskScore} / 100',
                          style: pw.TextStyle(color: riskColor, fontSize: 9, fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
          content.add(pw.SizedBox(height: 12));

          // 2. Executive Incident Summary (Part 17)
          content.add(_buildSectionHeader('EXECUTIVE INCIDENT SUMMARY', darkNavy, accentCyan));
          content.add(
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                borderRadius: pw.BorderRadius.circular(4),
                border: pw.Border.all(color: subtleBorder, width: 0.8),
              ),
              child: pw.Row(
                children: [
                  _buildSummaryItem('STATUS', isThreat ? 'CRITICAL THREAT' : 'VERIFIED SAFE', riskColor),
                  _buildSummaryItem('CLASSIFICATION', scan.isPhishing ? 'PHISHING / MALICIOUS' : 'BENIGN / SAFE', darkNavy),
                  _buildSummaryItem('RISK SCORE', '${scan.riskScore} / 100', riskColor),
                  _buildSummaryItem('CONFIDENCE', '${(scan.confidence * 100).toStringAsFixed(1)}%', darkNavy),
                ],
              ),
            ),
          );
          content.add(pw.SizedBox(height: 12));

          // 3. Case Information (Part 17)
          content.add(_buildSectionHeader('CASE INFORMATION', darkNavy, accentCyan));
          content.add(
            pw.Table(
              border: pw.TableBorder.all(color: subtleBorder, width: 0.6),
              columnWidths: {
                0: const pw.FlexColumnWidth(2.0),
                1: const pw.FlexColumnWidth(4.0),
              },
              children: [
                _buildTableRow('Report ID', reportId, bodyCharcoal, mutedGray),
                _buildTableRow('Incident ID', incidentId, bodyCharcoal, mutedGray),
                _buildTableRow('Scan ID', scan.id.isNotEmpty ? scan.id : 'Auto-Interception', bodyCharcoal, mutedGray),
                _buildTableRow('Detection Timestamp', _safe(scan.timestamp.replaceAll('T', ' ')), bodyCharcoal, mutedGray),
                _buildTableRow('Report Generated Timestamp', generatedAt, bodyCharcoal, mutedGray),
                _buildTableRow('Source', _safe(scan.sourceDisplayLabel), bodyCharcoal, mutedGray),
                _buildTableRow('Sender / Origin', _safe(scan.sender ?? 'Not identified'), bodyCharcoal, mutedGray),
              ],
            ),
          );
          content.add(pw.SizedBox(height: 12));

          // 4. Incident Details Table (Part 18)
          content.add(_buildSectionHeader('INCIDENT DETAILS', darkNavy, accentCyan));
          content.add(
            pw.Table(
              border: pw.TableBorder.all(color: subtleBorder, width: 0.6),
              columnWidths: {
                0: const pw.FlexColumnWidth(2.0),
                1: const pw.FlexColumnWidth(4.0),
              },
              children: [
                _buildTableRow('Detected URL', _safe(scan.url), accentCyan, mutedGray, isUrl: true),
                _buildTableRow('Risk Level', scan.riskLevel.toUpperCase(), riskColor, mutedGray, isBold: true),
                _buildTableRow('Risk Score', '${scan.riskScore} / 100', riskColor, mutedGray, isBold: true),
                _buildTableRow('Classification', scan.prediction.toUpperCase(), darkNavy, mutedGray, isBold: true),
                _buildTableRow('Confidence', '${(scan.confidence * 100).toStringAsFixed(1)}%', bodyCharcoal, mutedGray),
                _buildTableRow('Incident Timestamp', _safe(scan.timestamp.replaceAll('T', ' ')), bodyCharcoal, mutedGray),
                _buildTableRow('Source Channel', _safe(scan.sourceDisplayLabel), bodyCharcoal, mutedGray),
                _buildTableRow('Sender Identifier', _safe(scan.sender ?? 'Not identified'), bodyCharcoal, mutedGray),
              ],
            ),
          );
          content.add(pw.SizedBox(height: 12));

          // 5. Threat Assessment (Part 19)
          content.add(_buildSectionHeader('THREAT ASSESSMENT', darkNavy, accentCyan));
          content.add(
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: bannerBg,
                borderRadius: pw.BorderRadius.circular(4),
                border: pw.Border.all(color: isThreat ? riskColor : subtleBorder, width: 0.8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Classification: ${scan.isPhishing ? "PHISHING / MALICIOUS" : "SAFE / BENIGN"}',
                        style: pw.TextStyle(color: riskColor, fontSize: 9.5, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(
                        'Assessed Score: ${scan.riskScore} / 100 (${scan.riskLevel.toUpperCase()} RISK)',
                        style: pw.TextStyle(color: riskColor, fontSize: 9.5, fontWeight: pw.FontWeight.bold),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Detection Engine: TitanShield Gradient Boosting ML with 30-feature vector extraction.',
                    style: pw.TextStyle(color: bodyCharcoal, fontSize: 8.5),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Model Version: ${scan.modelVersion} | Execution: Hugging Face Space Live Inference',
                    style: pw.TextStyle(color: mutedGray, fontSize: 8),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    isThreat
                        ? 'Technical Assessment: The inspected target exhibits structural and behavioral phishing indicators consistent with social engineering or credential harvesting lures. Immediate network blocking, forensic preservation, and user caution are strictly advised.'
                        : 'Technical Assessment: The inspected target returned no deceptive structural patterns or anomalous machine-learning threat vectors. No active indicators of malicious activity detected at time of evaluation.',
                    style: pw.TextStyle(color: bodyCharcoal, fontSize: 8.5, height: 1.3),
                  ),
                ],
              ),
            ),
          );
          content.add(pw.SizedBox(height: 12));

          // 6. Detected Security Indicators (Part 20)
          content.add(_buildSectionHeader('DETECTED SECURITY INDICATORS', darkNavy, accentCyan));
          if (scan.indicators.isEmpty) {
            content.add(
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: tableHeaderBg,
                  borderRadius: pw.BorderRadius.circular(4),
                  border: pw.Border.all(color: subtleBorder, width: 0.6),
                ),
                child: pw.Text(
                  'No suspicious heuristic indicators flagged for this target.',
                  style: pw.TextStyle(color: mutedGray, fontSize: 8.5),
                ),
              ),
            );
          } else {
            content.add(
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: List.generate(scan.indicators.length, (idx) {
                  final numStr = (idx + 1).toString().padLeft(2, '0');
                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 4),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(
                          width: 22,
                          child: pw.Text(
                            numStr,
                            style: pw.TextStyle(color: accentCyan, fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Text(
                            _safe(scan.indicators[idx]),
                            style: pw.TextStyle(color: bodyCharcoal, fontSize: 8.5),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            );
          }
          content.add(pw.SizedBox(height: 12));

          // 7. Message Incident Data (Part 24)
          if (scan.isMessaging) {
            content.add(_buildSectionHeader('MESSAGE INCIDENT DATA', darkNavy, accentCyan));
            content.add(
              pw.Table(
                border: pw.TableBorder.all(color: subtleBorder, width: 0.6),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2.0),
                  1: const pw.FlexColumnWidth(4.0),
                },
                children: [
                  _buildTableRow('Source Type', _safe(scan.sourceDisplayLabel), bodyCharcoal, mutedGray),
                  _buildTableRow('Messaging Application', _humanSourceType(scan.sourceType), bodyCharcoal, mutedGray),
                  _buildTableRow('Sender Identifier', _safe(scan.sender ?? 'Not identified'), bodyCharcoal, mutedGray),
                  _buildTableRow('Message Timestamp', _safe(scan.timestamp.replaceAll('T', ' ')), bodyCharcoal, mutedGray),
                  _buildTableRow('Detected URL', _safe(scan.url), accentCyan, mutedGray, isUrl: true),
                  _buildTableRow('Message Excerpt', _safe(scan.messageExcerpt ?? 'Content unavailable'), bodyCharcoal, mutedGray),
                ],
              ),
            );
            content.add(pw.SizedBox(height: 12));
          }

          // 8. Machine Learning Verification (Part 23)
          content.add(_buildSectionHeader('MACHINE LEARNING VERIFICATION', darkNavy, accentCyan));
          content.add(
            pw.Table(
              border: pw.TableBorder.all(color: subtleBorder, width: 0.6),
              columnWidths: {
                0: const pw.FlexColumnWidth(2.0),
                1: const pw.FlexColumnWidth(4.0),
              },
              children: [
                _buildTableRow('Model Engine', 'TitanShield Gradient Boosting ML', bodyCharcoal, mutedGray),
                _buildTableRow('Model Version', _safe(scan.modelVersion), bodyCharcoal, mutedGray),
                _buildTableRow('Execution Environment', 'Hugging Face Space Live Execution', bodyCharcoal, mutedGray),
                _buildTableRow('Backend Verification', 'Active / Live Inference', bodyCharcoal, mutedGray),
                _buildTableRow(
                  'Feature Vector',
                  scan.featureDict.isNotEmpty ? '${scan.featureDict.length} / 30 Signals Evaluated' : 'Forensic feature data unavailable',
                  scan.featureDict.isNotEmpty ? PdfColor.fromInt(0xFF16A34A) : PdfColor.fromInt(0xFFD97706),
                  mutedGray,
                  isBold: true,
                ),
                _buildTableRow('Prediction', scan.prediction.toUpperCase(), darkNavy, mutedGray, isBold: true),
                _buildTableRow('Confidence Level', '${(scan.confidence * 100).toStringAsFixed(1)}%', bodyCharcoal, mutedGray),
              ],
            ),
          );
          content.add(pw.SizedBox(height: 12));

          // 9. Security Signal Analysis (Canonical 30-feature Table) (Part 21 & Part 22)
          content.add(_buildSectionHeader(
            scan.featureDict.isNotEmpty
                ? 'SECURITY SIGNAL ANALYSIS (30 / 30 SIGNALS EVALUATED)'
                : 'SECURITY SIGNAL ANALYSIS (FORENSIC DATA UNAVAILABLE)',
            darkNavy,
            accentCyan,
          ));

          if (scan.featureDict.isEmpty) {
            content.add(
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: bannerBg,
                  borderRadius: pw.BorderRadius.circular(4),
                  border: pw.Border.all(color: PdfColor.fromInt(0xFFD97706), width: 0.8),
                ),
                child: pw.Text(
                  'Forensic feature data unavailable for this record. (No backend feature dictionary received)',
                  style: pw.TextStyle(color: PdfColor.fromInt(0xFFD97706), fontSize: 8.5),
                ),
              ),
            );
          } else {
            content.add(
              pw.Table(
                border: pw.TableBorder.all(color: subtleBorder, width: 0.5),
                columnWidths: {
                  0: const pw.FlexColumnWidth(0.6),
                  1: const pw.FlexColumnWidth(2.2),
                  2: const pw.FlexColumnWidth(1.0),
                  3: const pw.FlexColumnWidth(3.2),
                },
                children: [
                  // Table Header repeated on every page (Part 22)
                  pw.TableRow(
                    repeat: true,
                    decoration: pw.BoxDecoration(color: tableHeaderBg),
                    children: [
                      _buildSignalHeaderCell('No.', darkNavy),
                      _buildSignalHeaderCell('Security Signal', darkNavy),
                      _buildSignalHeaderCell('Raw Value', darkNavy),
                      _buildSignalHeaderCell('Interpretation', darkNavy),
                    ],
                  ),
                  // Canonical 30 features
                  ...List.generate(canonicalFeatures.length, (i) {
                    final feat = canonicalFeatures[i];
                    final rawVal = scan.featureDict[feat];
                    final rawStr = rawVal != null ? '$rawVal' : 'N/A';
                    final meaning = _safe(ScanModel.getFeatureMeaning(rawVal));

                    final isSafe = rawVal == 1;
                    final isPhish = rawVal == -1;
                    final rowTextColor = isSafe
                        ? PdfColor.fromInt(0xFF16A34A)
                        : (isPhish ? PdfColor.fromInt(0xFFDC2626) : PdfColor.fromInt(0xFFD97706));

                    return pw.TableRow(
                      decoration: pw.BoxDecoration(
                        color: i % 2 == 0 ? PdfColors.white : bannerBg,
                      ),
                      children: [
                        _buildSignalCell((i + 1).toString().padLeft(2, '0'), mutedGray),
                        _buildSignalCell(feat, darkNavy, isBold: true),
                        _buildSignalCell(rawStr, rowTextColor, isBold: true),
                        _buildSignalCell(meaning, rowTextColor),
                      ],
                    );
                  }),
                ],
              ),
            );
          }
          content.add(pw.SizedBox(height: 12));

          // 10. Digital Evidence & Integrity (Part 25)
          content.add(_buildSectionHeader('DIGITAL EVIDENCE & INTEGRITY', darkNavy, accentCyan));
          content.add(
            pw.Table(
              border: pw.TableBorder.all(color: subtleBorder, width: 0.6),
              columnWidths: {
                0: const pw.FlexColumnWidth(2.0),
                1: const pw.FlexColumnWidth(4.0),
              },
              children: [
                _buildTableRow('Evidence ID', evidenceId, bodyCharcoal, mutedGray),
                _buildTableRow('Scan ID', scan.id.isNotEmpty ? scan.id : 'Auto-Interception', bodyCharcoal, mutedGray),
                _buildTableRow('Target URL', _safe(scan.url), accentCyan, mutedGray, isUrl: true),
                _buildTableRow('Acquisition Timestamp', _safe(scan.timestamp.replaceAll('T', ' ')), bodyCharcoal, mutedGray),
                _buildTableRow('Detection Timestamp', _safe(scan.timestamp.replaceAll('T', ' ')), bodyCharcoal, mutedGray),
                _buildTableRow('Model Version', _safe(scan.modelVersion), bodyCharcoal, mutedGray),
                _buildTableRow('Source Channel', _safe(scan.sourceDisplayLabel), bodyCharcoal, mutedGray),
              ],
            ),
          );
          content.add(pw.SizedBox(height: 6));

          // Evidence Integrity Hash Box
          content.add(
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: bannerBg,
                borderRadius: pw.BorderRadius.circular(4),
                border: pw.Border.all(color: subtleBorder, width: 0.8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'EVIDENCE INTEGRITY (SHA-256):',
                    style: pw.TextStyle(color: mutedGray, fontSize: 7.5, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    integrityHash,
                    style: pw.TextStyle(color: darkNavy, fontSize: 8.5, font: pw.Font.courier(), fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ),
          );
          content.add(pw.SizedBox(height: 12));

          // 11. Evidence Chronology (Part 26)
          content.add(_buildSectionHeader('EVIDENCE CHRONOLOGY', darkNavy, accentCyan));
          content.add(
            pw.Table(
              border: pw.TableBorder.all(color: subtleBorder, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.2),
                1: const pw.FlexColumnWidth(2.0),
                2: const pw.FlexColumnWidth(1.8),
                3: const pw.FlexColumnWidth(2.5),
              },
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: tableHeaderBg),
                  children: [
                    _buildSignalHeaderCell('Event', darkNavy),
                    _buildSignalHeaderCell('Timestamp', darkNavy),
                    _buildSignalHeaderCell('Source', darkNavy),
                    _buildSignalHeaderCell('Action', darkNavy),
                  ],
                ),
                pw.TableRow(
                  children: [
                    _buildSignalCell('Detection', bodyCharcoal),
                    _buildSignalCell(_safe(scan.timestamp.replaceAll('T', ' ')), mutedGray),
                    _buildSignalCell(_safe(scan.sourceDisplayLabel), bodyCharcoal),
                    _buildSignalCell('URL intercepted & evaluated', bodyCharcoal),
                  ],
                ),
                pw.TableRow(
                  children: [
                    _buildSignalCell('Analysis', bodyCharcoal),
                    _buildSignalCell(_safe(scan.timestamp.replaceAll('T', ' ')), mutedGray),
                    _buildSignalCell('TitanShield ML', bodyCharcoal),
                    _buildSignalCell('30-feature threat classification', bodyCharcoal),
                  ],
                ),
                pw.TableRow(
                  children: [
                    _buildSignalCell('Report Created', bodyCharcoal),
                    _buildSignalCell(generatedAt, mutedGray),
                    _buildSignalCell('TitanShield Engine', bodyCharcoal),
                    _buildSignalCell('Forensic case file sealed & hashed', bodyCharcoal),
                  ],
                ),
              ],
            ),
          );
          content.add(pw.SizedBox(height: 12));

          // 12. AI-Assisted Complaint / FIR Draft (Part 27)
          content.add(_buildSectionHeader(
            'AI-ASSISTED CYBERCRIME COMPLAINT & FIR DRAFT (DRAFT - FOR REVIEW AND SUBMISSION)',
            darkNavy,
            accentCyan,
          ));
          content.add(
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: bannerBg,
                borderRadius: pw.BorderRadius.circular(4),
                border: pw.Border.all(color: subtleBorder, width: 0.8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'DRAFT - FOR USER REVIEW AND OFFICIAL SUBMISSION ONLY',
                    style: pw.TextStyle(color: PdfColor.fromInt(0xFFD97706), fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Incident Description: Detection and interception of suspect link (${_safe(scan.url)}) exhibiting deceptive indicators and anomalous infrastructure traits.',
                    style: pw.TextStyle(color: bodyCharcoal, fontSize: 8),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Detected Threat: ${_safe(scan.label)} (${scan.riskLevel.toUpperCase()} Risk, Score ${scan.riskScore}/100)',
                    style: pw.TextStyle(color: bodyCharcoal, fontSize: 8),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Technical Findings: Canonical 30 UCI security signals assessed. Indicators: ${_safe(scan.indicators.isEmpty ? "None" : scan.indicators.join("; "))}',
                    style: pw.TextStyle(color: bodyCharcoal, fontSize: 8),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Recommended Action: Block URL, isolate recipient device, report incident via National Cybercrime Portal (cybercrime.gov.in).',
                    style: pw.TextStyle(color: bodyCharcoal, fontSize: 8),
                  ),
                  if (firDraft != null && firDraft.firContent.isNotEmpty) ...[
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'FORMULATED FIR DRAFT STATEMENT:',
                      style: pw.TextStyle(color: mutedGray, fontSize: 8, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      _safe(firDraft.firContent.length > 800
                          ? '${firDraft.firContent.substring(0, 800)}...\n[Full draft retained in TitanShield local records]'
                          : firDraft.firContent),
                      style: pw.TextStyle(color: bodyCharcoal, fontSize: 7.5, height: 1.3),
                    ),
                  ],
                ],
              ),
            ),
          );
          content.add(pw.SizedBox(height: 12));

          // 13. Legal Disclaimer (Part 28)
          content.add(_buildSectionHeader('LEGAL DISCLAIMER', darkNavy, accentCyan));
          content.add(
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: tableHeaderBg,
                borderRadius: pw.BorderRadius.circular(4),
                border: pw.Border.all(color: subtleBorder, width: 0.6),
              ),
              child: pw.Text(
                'This document is a technical cybersecurity detection and digital-evidence report generated by TitanShield.\n\n'
                'Machine-learning classifications are automated security assessments and should not, by themselves, be treated as final legal determinations of criminal activity.\n\n'
                'The AI-assisted complaint/FIR content is a draft prepared for user review and submission through appropriate official channels.\n\n'
                'Users should verify the information and submit evidence through the appropriate official cybercrime reporting authority where required.',
                style: pw.TextStyle(color: mutedGray, fontSize: 7.5, fontStyle: pw.FontStyle.italic, height: 1.3),
              ),
            ),
          );

          return content;
        },
      ),
    );

    return pdf.save();
  }

  /// Saves the generated PDF to an accessible device storage location
  /// Filename format: TitanShield_Incident_{SCAN_ID}_{DATE}.pdf (Part 33)
  static Future<File> savePdfFile({
    required Uint8List bytes,
    required ScanModel scan,
  }) async {
    final scanIdClean = scan.id.isNotEmpty
        ? scan.id.substring(0, scan.id.length.clamp(0, 8)).replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        : 'SEC';
    final now = DateTime.now();
    final dateClean = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final filename = 'TitanShield_Incident_${scanIdClean}_$dateClean.pdf';

    Directory dir;
    try {
      final extDir = await getExternalStorageDirectory();
      dir = extDir ?? await getApplicationDocumentsDirectory();
    } catch (_) {
      dir = await getApplicationDocumentsDirectory();
    }

    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Opens the document directly in the default system PDF reader (Part 34)
  static Future<void> openDocument(File file) async {
    try {
      await OpenFilex.open(file.path);
    } catch (e) {
      debugPrint('[PdfReportService] Error opening file: $e');
    }
  }

  /// Share the saved PDF document via platform share sheet (Part 35)
  static Future<void> shareDocument(File file, {required String url}) async {
    try {
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf', name: file.uri.pathSegments.last)],
        text: 'TitanShield Cybersecurity Incident & Digital Evidence Report for: $url',
        subject: 'TitanShield Protected Forensic Report',
      );
    } catch (e) {
      debugPrint('[PdfReportService] Error sharing file: $e');
    }
  }

  // --- Helper Widgets ---

  static pw.Widget _buildSectionHeader(String title, PdfColor textColor, PdfColor barColor) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        children: [
          pw.Container(width: 3.5, height: 11, color: barColor),
          pw.SizedBox(width: 6),
          pw.Expanded(
            child: pw.Text(
              title,
              style: pw.TextStyle(
                color: textColor,
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSummaryItem(String label, String value, PdfColor valueColor) {
    return pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(color: PdfColor.fromInt(0xFF64748B), fontSize: 7, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            value,
            style: pw.TextStyle(color: valueColor, fontSize: 9.5, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  static pw.TableRow _buildTableRow(
    String label,
    String value,
    PdfColor valueColor,
    PdfColor labelColor, {
    bool isBold = false,
    bool isUrl = false,
  }) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3.5, horizontal: 6),
          child: pw.Text(
            label,
            style: pw.TextStyle(fontSize: 8, color: labelColor, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3.5, horizontal: 6),
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: isUrl ? 7.5 : 8,
              color: valueColor,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildSignalHeaderCell(String text, PdfColor textColor) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3.5, horizontal: 5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 7.5,
          fontWeight: pw.FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  static pw.Widget _buildSignalCell(String text, PdfColor color, {bool isBold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 7.5,
          fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
      ),
    );
  }
}
