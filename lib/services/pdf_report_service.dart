import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../models/scan_model.dart';
import '../models/fir_model.dart';

/// Professional Cybersecurity Incident & Digital Evidence PDF Generation Service
/// Strictly fulfills Parts 10, 12, 13, 14, 15, and 19.
class PdfReportService {
  /// Canonical 30 features list in strict order (Part 12 Section 4)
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

  /// Calculate real SHA-256 integrity hash from the scan evidence payload (Part 12 Section 7)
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

  /// Generate the professional 9-section PDF bytes
  static Future<Uint8List> generatePdfBytes({
    required ScanModel scan,
    FirDraftModel? firDraft,
  }) async {
    final pdf = pw.Document(
      title: 'TITANSHIELD Incident & Digital Evidence Report',
      author: 'TitanShield Cybersecurity Suite',
      subject: 'Automated Forensic Investigation & ML Threat Assessment',
    );

    final generatedAt = DateTime.now().toIso8601String().replaceAll('T', ' ').substring(0, 19);
    final reportId = 'TS-REP-${scan.id.isNotEmpty ? scan.id.substring(0, scan.id.length.clamp(0, 8)) : DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
    final incidentId = 'TS-INC-${scan.id.isNotEmpty ? scan.id.substring(0, scan.id.length.clamp(0, 8)) : "001"}';
    final integrityHash = calculateEvidenceHash(scan, firDraftContent: firDraft?.firContent);

    // Styling constants
    const primaryColor = PdfColor.fromInt(0xFF00E5FF);
    const darkBg = PdfColor.fromInt(0xFF0A0F1D);
    const textLight = PdfColor.fromInt(0xFFECEFF1);
    const textMuted = PdfColor.fromInt(0xFF90A4AE);
    final isThreat = scan.isPhishing || scan.riskScore >= 35;
    final riskColor = isThreat ? PdfColor.fromInt(0xFFFF1744) : PdfColor.fromInt(0xFF00E676);

    // Header & Footer helper
    pw.Widget buildHeader(pw.Context context) {
      return pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 8),
        margin: const pw.EdgeInsets.only(bottom: 12),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: primaryColor, width: 1.5)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Row(
              children: [
                pw.Container(
                  width: 14,
                  height: 14,
                  decoration: const pw.BoxDecoration(color: primaryColor, shape: pw.BoxShape.circle),
                ),
                pw.SizedBox(width: 8),
                pw.Text(
                  'TITANSHIELD CYBER DEFENSE',
                  style: pw.TextStyle(color: primaryColor, fontSize: 11, fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
            pw.Text(
              'FORENSIC REPORT | $reportId',
              style: const pw.TextStyle(color: textMuted, fontSize: 9),
            ),
          ],
        ),
      );
    }

    pw.Widget buildFooter(pw.Context context) {
      return pw.Container(
        padding: const pw.EdgeInsets.only(top: 8),
        margin: const pw.EdgeInsets.only(top: 12),
        decoration: const pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: PdfColors.grey700, width: 0.5)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'TitanShield Automated ML Forensic Evidence - Confidential',
              style: const pw.TextStyle(color: textMuted, fontSize: 8),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(color: textMuted, fontSize: 8),
            ),
          ],
        ),
      );
    }

    // PAGE 1: Sections 1, 2, 3, 5, 6
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: buildHeader,
        footer: buildFooter,
        build: (context) => [
          // Document Header / Banner
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: darkBg,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: primaryColor, width: 1),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'TITANSHIELD',
                  style: pw.TextStyle(color: primaryColor, fontSize: 20, fontWeight: pw.FontWeight.bold, letterSpacing: 1.5),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Cybersecurity Incident & Digital Evidence Report',
                  style: pw.TextStyle(color: textLight, fontSize: 13, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Automated threat investigation generated by TitanShield ML Defense Suite',
                  style: const pw.TextStyle(color: textMuted, fontSize: 9),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          // SECTION 1: Report Information
          _buildSectionHeader('SECTION 1 - REPORT INFORMATION'),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.5),
            children: [
              _buildTableRow('Report ID', reportId),
              _buildTableRow('Incident ID', incidentId),
              _buildTableRow('Scan ID', scan.id.isNotEmpty ? scan.id : 'Auto-Interception'),
              _buildTableRow('Generated Date/Time', generatedAt),
              _buildTableRow('Application', 'TitanShield Mobile Cybersecurity Defense Suite'),
              _buildTableRow('Model Version', 'TitanShield Gradient Boosting ML (${scan.modelVersion})'),
              _buildTableRow('Verification Source', 'Hugging Face Space Live Execution'),
            ],
          ),
          pw.SizedBox(height: 14),

          // SECTION 2: Incident Summary
          _buildSectionHeader('SECTION 2 - INCIDENT SUMMARY'),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.5),
            children: [
              _buildTableRow('Detected URL', scan.url),
              _buildTableRow('Risk Level', scan.riskLevel.toUpperCase(), valueColor: riskColor),
              _buildTableRow('Risk Score', '${scan.riskScore} / 100', valueColor: riskColor),
              _buildTableRow('Classification', scan.prediction.toUpperCase()),
              _buildTableRow('Confidence', '${(scan.confidence * 100).toStringAsFixed(1)}%'),
              _buildTableRow('Incident Timestamp', scan.timestamp.replaceAll('T', ' ').substring(0, scan.timestamp.length.clamp(0, 19))),
              _buildTableRow('Source', scan.sourceDisplayLabel),
              _buildTableRow('Sender / Origin', scan.sender ?? 'Not available'),
            ],
          ),
          pw.SizedBox(height: 14),

          // SECTION 3: Threat Assessment
          _buildSectionHeader('SECTION 3 - THREAT ASSESSMENT'),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: riskColor, width: 1),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Threat Classification: ${scan.isPhishing ? "PHISHING / MALICIOUS" : "SAFE / BENIGN"}',
                        style: pw.TextStyle(color: riskColor, fontSize: 11, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Risk Score: ${scan.riskScore} / 100',
                        style: pw.TextStyle(color: riskColor, fontSize: 11, fontWeight: pw.FontWeight.bold)),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Text('Detection Engine: TitanShield GradientBoostingClassifier with 30-feature vector extraction.',
                    style: const pw.TextStyle(color: textLight, fontSize: 9)),
                pw.SizedBox(height: 4),
                pw.Text('Indicators Detected: ${scan.indicators.isEmpty ? "None" : scan.indicators.join(", ")}',
                    style: const pw.TextStyle(color: textLight, fontSize: 9)),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          // SECTION 5: Machine Learning Verification
          _buildSectionHeader('SECTION 5 - MACHINE LEARNING VERIFICATION'),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.5),
            children: [
              _buildTableRow('Model Engine', 'TitanShield Gradient Boosting ML'),
              _buildTableRow('Model Version', scan.modelVersion),
              _buildTableRow('Execution Environment', 'Hugging Face Space Live Execution'),
              _buildTableRow('Backend Verification', 'Active / Live Serverless Inference'),
              _buildTableRow('Security Signals', '${scan.featureDict.length} / 30 Signals Evaluated'),
              _buildTableRow('Prediction', scan.prediction.toUpperCase()),
              _buildTableRow('Confidence Level', '${(scan.confidence * 100).toStringAsFixed(1)}%'),
            ],
          ),
          pw.SizedBox(height: 14),

          // SECTION 6: Message Incident Data (if applicable)
          if (scan.isMessaging) ...[
            _buildSectionHeader('SECTION 6 - MESSAGE INCIDENT DATA'),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.5),
              children: [
                _buildTableRow('Source Type', scan.sourceDisplayLabel),
                _buildTableRow('Messaging Application', scan.sourceType),
                _buildTableRow('Sender Identifier', scan.sender ?? 'Not available'),
                _buildTableRow('Message Timestamp', scan.timestamp),
                _buildTableRow('Detected URL', scan.url),
                _buildTableRow('Message Excerpt', scan.messageExcerpt ?? 'Not available'),
              ],
            ),
            pw.SizedBox(height: 14),
          ],
        ],
      ),
    );

    // PAGE 2: Section 4 (30 Security Signals Table), Section 7, Section 8, Section 9
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: buildHeader,
        footer: buildFooter,
        build: (context) => [
          // SECTION 4: 30 Security Signals Table
          _buildSectionHeader('SECTION 4 - 30 FORENSIC SECURITY SIGNALS'),
          if (scan.featureDict.isEmpty) ...[
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.amber, width: 0.8),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                'Forensic feature data unavailable for this record.',
                style: const pw.TextStyle(color: PdfColors.amber, fontSize: 10),
              ),
            ),
          ] else ...[
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(2.2),
                1: const pw.FlexColumnWidth(0.8),
                2: const pw.FlexColumnWidth(3.0),
              },
              children: [
                // Header row
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: darkBg),
                  children: [
                    _buildCell('Security Signal', isHeader: true),
                    _buildCell('Value', isHeader: true),
                    _buildCell('Forensic Interpretation', isHeader: true),
                  ],
                ),
                // 30 canonical signals
                ...canonicalFeatures.map((feat) {
                  final val = scan.featureDict[feat];
                  final valStr = val != null ? '$val' : 'N/A';
                  final meaning = ScanModel.getFeatureMeaning(val).replaceAll('—', '-');
                  final isSafe = val == 1;
                  final isPhish = val == -1;
                  final c = isSafe ? PdfColors.green800 : (isPhish ? PdfColors.red800 : PdfColors.orange800);

                  return pw.TableRow(
                    children: [
                      _buildCell(feat),
                      _buildCell(valStr, textColor: c),
                      _buildCell(meaning, textColor: c),
                    ],
                  );
                }),
              ],
            ),
          ],
          pw.SizedBox(height: 14),

          // SECTION 7: Digital Evidence
          _buildSectionHeader('SECTION 7 - DIGITAL EVIDENCE & INTEGRITY'),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.5),
            children: [
              _buildTableRow('Evidence ID', 'TS-EVD-${scan.id.isNotEmpty ? scan.id : "001"}'),
              _buildTableRow('Scan ID', scan.id.isNotEmpty ? scan.id : 'Auto-Interception'),
              _buildTableRow('Target URL', scan.url),
              _buildTableRow('Acquisition Timestamp', scan.timestamp),
              _buildTableRow('Detection Timestamp', scan.timestamp),
              _buildTableRow('Model Version', scan.modelVersion),
              _buildTableRow('Source Channel', scan.sourceDisplayLabel),
              _buildTableRow('Evidence Integrity Hash\nSHA-256', integrityHash, isMonospace: true),
            ],
          ),
          pw.SizedBox(height: 14),

          // SECTION 8: Cybercrime Incident Report / Complaint Draft
          _buildSectionHeader('SECTION 8 - CYBERCRIME INCIDENT REPORT'),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: primaryColor, width: 0.8),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  firDraft != null ? 'FIR / COMPLAINT DRAFT' : 'INCIDENT INVESTIGATION SUMMARY',
                  style: pw.TextStyle(color: primaryColor, fontSize: 10, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Incident Description: Automated detection of suspicious URL link (${scan.url}) exhibiting phishing and deceptive markers.',
                  style: const pw.TextStyle(color: textLight, fontSize: 8.5),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'Detected Threat: ${scan.label} (${scan.riskLevel} Risk, Score ${scan.riskScore}/100)',
                  style: const pw.TextStyle(color: textLight, fontSize: 8.5),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'Forensic Findings: ${scan.featureDict.length} UCI canonical forensic features evaluated. Markers: ${scan.indicators.isEmpty ? "None" : scan.indicators.join("; ")}',
                  style: const pw.TextStyle(color: textLight, fontSize: 8.5),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'Recommended Action: Block URL, preserve technical evidence, avoid entering credentials, report to national cybercrime reporting portal.',
                  style: const pw.TextStyle(color: textLight, fontSize: 8.5),
                ),
                if (firDraft != null && firDraft.firContent.isNotEmpty) ...[
                  pw.SizedBox(height: 6),
                  pw.Text(
                    '--- FIR DRAFT EXTRACT ---',
                    style: pw.TextStyle(color: textMuted, fontSize: 8, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    firDraft.firContent.length > 500
                        ? '${firDraft.firContent.substring(0, 500)}...\n[Full FIR draft attached in TitanShield complaint database]'
                        : firDraft.firContent,
                    style: const pw.TextStyle(color: textLight, fontSize: 8),
                  ),
                ],
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          // SECTION 9: Legal Disclaimer
          _buildSectionHeader('SECTION 9 - LEGAL DISCLAIMER'),
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey700, width: 0.5),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Text(
              'This document is a technical cybersecurity detection and digital-evidence report generated by TitanShield.\n\n'
              'The machine-learning classification represents an automated security assessment and should not by itself be treated as a final legal determination of criminal activity.\n\n'
              'Users should submit verified evidence through the appropriate official cybercrime reporting channels where required.',
              style: pw.TextStyle(color: textMuted, fontSize: 7.5, fontStyle: pw.FontStyle.italic),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  /// Saves the generated PDF to an accessible device storage location
  /// Filename format: TitanShield_Incident_{SCAN_ID}_{DATE}.pdf (Part 13 requirement)
  static Future<File> savePdfFile({
    required Uint8List bytes,
    required ScanModel scan,
  }) async {
    final scanIdClean = scan.id.isNotEmpty
        ? scan.id.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')
        : 'SEC';
    final dateClean = DateTime.now().toIso8601String().replaceAll(':', '-').replaceAll('.', '-');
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

  /// Share or open the saved PDF document via platform share sheet (Part 13)
  static Future<void> shareOrOpenDocument(File file, {required String url}) async {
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

  // Helper formatting widgets
  static pw.Widget _buildSectionHeader(String title) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          color: const PdfColor.fromInt(0xFF00E5FF),
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  static pw.TableRow _buildTableRow(String label, String value, {PdfColor? valueColor, bool isMonospace = false}) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
          child: pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey400),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 8.5,
              color: valueColor ?? PdfColors.white,
              fontWeight: isMonospace ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildCell(String text, {bool isHeader = false, PdfColor? textColor}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3.5, horizontal: 5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isHeader ? 8 : 7.5,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: textColor ?? (isHeader ? const PdfColor.fromInt(0xFF00E5FF) : PdfColors.white),
        ),
      ),
    );
  }
}
