import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/colors.dart';
import '../../models/scan_model.dart';
import '../../models/evidence_model.dart';
import '../../services/api_service.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/neon_button.dart';
import '../../widgets/risk_badge.dart';
import '../../widgets/secure_document_exporter.dart';
import '../complaint/report_complaint_screen.dart';

/// Threat Details screen for deeply inspecting detected links
/// Strictly fulfills Part 19 & Part 20
class ThreatDetailsScreen extends StatefulWidget {
  final ScanModel scan;

  const ThreatDetailsScreen({super.key, required this.scan});

  @override
  State<ThreatDetailsScreen> createState() => _ThreatDetailsScreenState();
}

class _ThreatDetailsScreenState extends State<ThreatDetailsScreen> {
  bool isSavingEvidence = false;
  bool isEvidenceSaved = false;
  bool isSignalsExpanded = true;

  Color get statusColor {
    final level = widget.scan.riskLevel.toUpperCase();
    if (level == 'CRITICAL' || widget.scan.riskScore >= 85) {
      return AppColors.dangerRed;
    } else if (level == 'HIGH' || widget.scan.riskScore >= 50) {
      return const Color(0xFFFF5722);
    } else if (level == 'MEDIUM' || widget.scan.riskScore >= 35) {
      return AppColors.warningAmber;
    }
    return AppColors.safeGreen;
  }

  Future<void> _saveEvidence() async {
    setState(() => isSavingEvidence = true);
    try {
      final ev = EvidenceModel(
        id: '',
        scanId: widget.scan.id,
        url: widget.scan.url,
        riskLevel: widget.scan.riskLevel,
        riskScore: widget.scan.riskScore,
        source: widget.scan.sourceType == 'sms'
            ? 'SMS Link Protection (${widget.scan.sender ?? 'SMS'})'
            : 'Manual URL Scan',
        notes: 'Preserved threat incident. Markers: ${widget.scan.indicators.isEmpty ? 'None' : widget.scan.indicators.join(', ')}',
        createdAt: DateTime.now().toIso8601String(),
      );
      await ApiService.saveEvidence(ev);
      if (!mounted) return;
      setState(() {
        isSavingEvidence = false;
        isEvidenceSaved = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Digital evidence preserved in TitanShield Vault."),
          backgroundColor: AppColors.safeGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => isSavingEvidence = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to save evidence: $e"),
          backgroundColor: AppColors.dangerRed,
        ),
      );
    }
  }

  void _copyUrl() {
    Clipboard.setData(ClipboardData(text: widget.scan.url));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("URL copied to clipboard")),
    );
  }

  void _copyCompleteReport() {
    final s = widget.scan;
    final buffer = StringBuffer()
      ..writeln("=== TITANSHIELD CYBERSECURITY INCIDENT REPORT ===")
      ..writeln("Scan ID: ${s.id.isNotEmpty ? s.id : 'Auto-Interception'}")
      ..writeln("Detected URL: ${s.url}")
      ..writeln("Classification: ${s.prediction.toUpperCase()} (${s.riskLevel} Risk)")
      ..writeln("Risk Score: ${s.riskScore}/100")
      ..writeln("Confidence: ${(s.confidence * 100).toStringAsFixed(1)}%")
      ..writeln("Source: ${s.sourceDisplayLabel}")
      ..writeln("Sender: ${s.sender ?? 'N/A'}")
      ..writeln("Detected Time: ${s.timestamp}")
      ..writeln("Indicators: ${s.indicators.isEmpty ? 'None' : s.indicators.join(', ')}")
      ..writeln("\n--- 30 FORENSIC SECURITY SIGNALS ---");

    if (s.featureDict.isEmpty) {
      buffer.writeln("Forensic feature data unavailable for this record.");
    } else {
      for (final entry in s.featureDict.entries) {
        buffer.writeln("${entry.key}: ${ScanModel.getFeatureMeaning(entry.value)}");
      }
    }

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Complete Technical Forensic Report copied to clipboard."),
        backgroundColor: AppColors.safeGreen,
      ),
    );
  }

  void _downloadDocuments() {
    SecureDocumentExporter.exportReport(
      context: context,
      scan: widget.scan,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scan = widget.scan;
    final isThreat = scan.isPhishing || scan.riskScore >= 35;
    final isMessaging = scan.isMessaging;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isThreat ? "Threat Forensics" : "Security Details"),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy, size: 20),
            onPressed: _copyUrl,
            tooltip: "Copy URL",
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Primary Threat Status Banner (Part 20)
              CyberCard(
                borderColor: statusColor,
                backgroundColor: statusColor.withValues(alpha: 0.08),
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: statusColor.withValues(alpha: 0.18),
                          ),
                          child: Icon(
                            isThreat ? Icons.warning_rounded : Icons.check_circle_rounded,
                            color: statusColor,
                            size: 36,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isThreat ? "⚠️ THREAT DETECTED" : "VERIFIED SAFE",
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "${scan.riskLevel.toUpperCase()} RISK",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        RiskBadge(level: scan.riskLevel, score: scan.riskScore),
                      ],
                    ),
                    const Divider(color: AppColors.border, height: 24),
                    // URL display
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("ANALYZED URL", style: TextStyle(color: AppColors.textMuted, fontSize: 10, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          SelectableText(
                            scan.url,
                            style: const TextStyle(color: AppColors.primaryNeon, fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 2. Source & Metadata Card (Part 20 requirement: Source, Sender, Detected time)
              CyberCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Source & Interception", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    const Divider(color: AppColors.border, height: 16),
                    _buildMetaRow("Source:", isMessaging ? scan.sourceDisplayLabel : "Manual URL Scanner"),
                    if (isMessaging && scan.sender != null) ...[
                      const SizedBox(height: 8),
                      _buildMetaRow("Sender:", scan.sender!),
                    ],
                    const SizedBox(height: 8),
                    _buildMetaRow("Detected At:", scan.timestamp.length >= 16 ? scan.timestamp.substring(0, 16).replaceAll('T', ' ') : "Just now"),
                    const SizedBox(height: 8),
                    _buildMetaRow("Prediction:", scan.prediction.toUpperCase()),
                    const SizedBox(height: 8),
                    _buildMetaRow("Risk Level:", scan.riskLevel.toUpperCase()),
                    const SizedBox(height: 8),
                    _buildMetaRow("Risk Score:", "${scan.riskScore} / 100"),
                    const SizedBox(height: 8),
                    _buildMetaRow("Confidence:", "${(scan.confidence * 100).toStringAsFixed(1)}%"),
                    if (scan.messageExcerpt != null && scan.messageExcerpt!.isNotEmpty) ...[
                      const Divider(color: AppColors.border, height: 18),
                      const Text("Message Snippet:", style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(
                        "\"${scan.messageExcerpt}\"",
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 3. Security Indicators Section (Part 7)
              CyberCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.shield_outlined, color: AppColors.primary, size: 20),
                        SizedBox(width: 8),
                        Text("Security Indicators", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    const Divider(color: AppColors.border, height: 16),
                    if (scan.indicators.isEmpty)
                      const Text(
                        "No suspicious indicators detected.",
                        style: TextStyle(color: AppColors.safeGreen, fontSize: 13),
                      )
                    else
                      ...scan.indicators.map(
                        (ind) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("• ", style: TextStyle(color: AppColors.dangerRed, fontWeight: FontWeight.bold, fontSize: 14)),
                              Expanded(
                                child: Text(ind, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 4. 30 Security Signals (Expandable Section) (Part 8 & Part 20)
              CyberCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => setState(() => isSignalsExpanded = !isSignalsExpanded),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.analytics_outlined, color: AppColors.primary, size: 20),
                              const SizedBox(width: 8),
                              const Text(
                                "30 Security Signals",
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  "${scan.featuresExtracted} Signals",
                                  style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          Icon(
                            isSignalsExpanded ? Icons.expand_less : Icons.expand_more,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                    if (isSignalsExpanded) ...[
                      const Divider(color: AppColors.border, height: 18),
                      if (scan.featureDict.isEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: const [
                              Icon(Icons.info_outline, color: AppColors.textMuted, size: 28),
                              SizedBox(height: 8),
                              Text(
                                "Feature data unavailable",
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                "Forensic security signals were not returned for this record.",
                                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        ...ScanModel.featureGroups.entries.map((entry) {
                          final groupName = entry.key;
                          final featureNames = entry.value;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Text(
                                  groupName,
                                  style: const TextStyle(
                                    color: AppColors.primaryNeon,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              ...featureNames.map((feat) {
                                final hasKey = scan.featureDict.containsKey(feat);
                                final rawVal = scan.featureDict[feat];
                                final isSafe = rawVal == 1;
                                final isMalicious = rawVal == -1;
                                final color = !hasKey
                                    ? AppColors.textMuted
                                    : (isSafe
                                        ? AppColors.safeGreen
                                        : (isMalicious ? AppColors.dangerRed : AppColors.warningAmber));

                                final valueDisplay = hasKey
                                    ? ScanModel.getFeatureMeaning(rawVal)
                                    : "Unknown";

                                return Container(
                                  padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 10),
                                  margin: const EdgeInsets.only(bottom: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: color.withValues(alpha: 0.35)),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          feat,
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: color.withValues(alpha: 0.4)),
                                        ),
                                        child: Text(
                                          valueDisplay,
                                          style: TextStyle(
                                            color: color,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              const SizedBox(height: 6),
                            ],
                          );
                        }),
                      ],
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 5. Scan Information (Model & Scan ID) (Part 20)
              CyberCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Model & System Verification", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    const Divider(color: AppColors.border, height: 16),
                    _buildMetaRow("Model Engine:", "TitanShield Gradient Boosting ML (${scan.modelVersion})"),
                    const SizedBox(height: 6),
                    _buildMetaRow("Scan ID:", scan.id.isNotEmpty ? scan.id : "Auto-Interception"),
                    const SizedBox(height: 6),
                    _buildMetaRow("Verification:", "Hugging Face Space Live Execution"),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Action Buttons
              if (isThreat) ...[
                NeonButton(
                  text: isEvidenceSaved ? "EVIDENCE PRESERVED IN VAULT" : "PRESERVE DIGITAL EVIDENCE",
                  icon: isEvidenceSaved ? Icons.check_circle : Icons.save_alt,
                  isLoading: isSavingEvidence,
                  color: isEvidenceSaved ? AppColors.safeGreen : AppColors.primary,
                  onPressed: isEvidenceSaved ? null : _saveEvidence,
                ),
                const SizedBox(height: 12),
                NeonButton(
                  text: "REPORT CYBERCRIME COMPLAINT",
                  icon: Icons.gavel,
                  color: AppColors.dangerRed,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReportComplaintScreen(initialUrl: scan.url),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],

              NeonButton(
                text: "COPY COMPLETE REPORT",
                icon: Icons.copy,
                isOutlined: true,
                onPressed: _copyCompleteReport,
              ),
              const SizedBox(height: 12),

              NeonButton(
                text: "🔒 DOWNLOAD DOCUMENTS",
                icon: Icons.lock_outline,
                color: AppColors.primaryNeon,
                onPressed: _downloadDocuments,
              ),
              const SizedBox(height: 12),

              NeonButton(
                text: "Back to Dashboard",
                isOutlined: true,
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
