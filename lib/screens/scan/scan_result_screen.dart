import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/colors.dart';
import '../../models/scan_model.dart';
import '../../models/evidence_model.dart';
import '../../services/api_service.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/neon_button.dart';
import '../../widgets/risk_badge.dart';
import '../complaint/report_complaint_screen.dart';

class ScanResultScreen extends StatefulWidget {
  final ScanModel scan;

  const ScanResultScreen({super.key, required this.scan});

  @override
  State<ScanResultScreen> createState() => _ScanResultScreenState();
}

class _ScanResultScreenState extends State<ScanResultScreen> {
  bool isSavingEvidence = false;
  bool isEvidenceSaved = false;

  Color get statusColor {
    final level = widget.scan.riskLevel.toUpperCase();
    if (level == 'CRITICAL' || widget.scan.riskScore >= 85) {
      return AppColors.dangerRed;
    } else if (level == 'HIGH' || widget.scan.riskScore >= 50) {
      return const Color(0xFFFF5722); // Deep Orange
    } else if (level == 'MEDIUM' || widget.scan.riskScore >= 35) {
      return AppColors.warningAmber;
    }
    return AppColors.safeGreen;
  }

  IconData get statusIcon {
    final level = widget.scan.riskLevel.toUpperCase();
    if (level == 'CRITICAL' || widget.scan.isPhishing) {
      return Icons.gpp_bad_rounded;
    } else if (level == 'HIGH' || level == 'MEDIUM') {
      return Icons.warning_amber_rounded;
    }
    return Icons.verified_user_rounded;
  }

  String get threatHeadline {
    final level = widget.scan.riskLevel.toUpperCase();
    if (level == 'CRITICAL' || widget.scan.isPhishing) {
      return "PHISHING THREAT DETECTED";
    } else if (level == 'HIGH') {
      return "HIGH RISK URL DETECTED";
    } else if (level == 'MEDIUM') {
      return "SUSPICIOUS LINK DETECTED";
    }
    return "VERIFIED SAFE LINK";
  }

  String get threatSubheadline {
    final level = widget.scan.riskLevel.toUpperCase();
    if (level == 'CRITICAL' || widget.scan.isPhishing) {
      return "🚨 Deceptive phishing patterns identified. Do NOT enter credentials or submit data.";
    } else if (level == 'HIGH') {
      return "⚠️ Elevated threat indicators detected. Avoid visiting or downloading files.";
    } else if (level == 'MEDIUM') {
      return "⚡ Suspicious anomalies detected. Proceed with heightened vigilance.";
    }
    return "✓ Authentic domain and URL structure verified by 30-feature security model.";
  }

  Future<void> _saveEvidence() async {
    setState(() {
      isSavingEvidence = true;
    });

    try {
      final ev = EvidenceModel(
        id: '',
        scanId: widget.scan.id,
        url: widget.scan.url,
        riskLevel: widget.scan.riskLevel,
        riskScore: widget.scan.riskScore,
        source: "Manual URL Scan",
        notes: "Preserved threat incident. Markers: ${widget.scan.indicators.isEmpty ? 'None' : widget.scan.indicators.join(', ')}",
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
      setState(() {
        isSavingEvidence = false;
      });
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

  @override
  Widget build(BuildContext context) {
    final isThreat = widget.scan.isPhishing || widget.scan.riskScore >= 35;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Scan Analysis Result"),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy),
            onPressed: _copyUrl,
            tooltip: "Copy URL",
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Result Status Hero Card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: statusColor.withOpacity(0.12),
                  border: Border.all(color: statusColor, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: statusColor.withOpacity(0.3),
                      blurRadius: 30,
                      spreadRadius: 3,
                    ),
                  ],
                ),
                child: Icon(statusIcon, size: 70, color: statusColor),
              ),
              const SizedBox(height: 18),

              Text(
                threatHeadline,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),

              Text(
                threatSubheadline,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),

              RiskBadge(level: widget.scan.riskLevel, score: widget.scan.riskScore),

              const SizedBox(height: 24),

              // Technical Details Card (Part 6)
              CyberCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "URL Forensics Telemetry",
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildDetailRow("Target URL", widget.scan.url, isLink: true),
                    const Divider(color: AppColors.border, height: 20),
                    _buildDetailRow("Domain / Host", widget.scan.domain.isNotEmpty ? widget.scan.domain : "Derived from URL"),
                    const Divider(color: AppColors.border, height: 20),
                    _buildDetailRow("Prediction", widget.scan.label),
                    const Divider(color: AppColors.border, height: 20),
                    _buildDetailRow("Risk Level", widget.scan.riskLevel),
                    const Divider(color: AppColors.border, height: 20),
                    _buildDetailRow("Risk Score", "${widget.scan.riskScore} / 100"),
                    const Divider(color: AppColors.border, height: 20),
                    _buildDetailRow("Confidence", "${(widget.scan.confidence * 100).toStringAsFixed(1)}%"),
                    const Divider(color: AppColors.border, height: 20),
                    _buildDetailRow("Model Engine", "TitanShield GradientBoosting (v${widget.scan.modelVersion})"),
                    const Divider(color: AppColors.border, height: 20),
                    _buildDetailRow("Features Analyzed", "${widget.scan.featuresExtracted} Security Signals"),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Security Indicators Card (Part 7)
              CyberCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          widget.scan.indicators.isNotEmpty ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                          color: widget.scan.indicators.isNotEmpty ? AppColors.warningAmber : AppColors.safeGreen,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          "Security Indicators",
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    if (widget.scan.indicators.isNotEmpty) ...[
                      ...widget.scan.indicators.map(
                        (ind) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(Icons.arrow_right_rounded, color: AppColors.dangerRed, size: 18),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  ind,
                                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, height: 1.3),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else ...[
                      const Row(
                        children: [
                          Icon(Icons.shield_outlined, color: AppColors.safeGreen, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "No suspicious indicators detected.",
                              style: TextStyle(color: AppColors.safeGreen, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Expandable 30 Security Signals Analysis (Part 8)
              _build30FeatureSignalsSection(),

              const SizedBox(height: 24),

              // Action Buttons
              if (isThreat) ...[
                NeonButton(
                  text: isEvidenceSaved ? "EVIDENCE PRESERVED ✓" : "SAVE DIGITAL EVIDENCE",
                  icon: Icons.shield,
                  color: isEvidenceSaved ? AppColors.safeGreen : AppColors.primary,
                  isLoading: isSavingEvidence,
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
                        builder: (_) => ReportComplaintScreen(initialUrl: widget.scan.url),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],

              NeonButton(
                text: "Scan Another URL",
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

  /// Builds the structured, expandable 30-feature security analysis card (Part 8)
  Widget _build30FeatureSignalsSection() {
    final featureDict = widget.scan.featureDict;
    final hasFeatures = featureDict.isNotEmpty;

    return CyberCard(
      padding: const EdgeInsets.all(18),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: false,
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.zero,
          leading: const Icon(Icons.analytics_outlined, color: AppColors.primary),
          title: const Text(
            "30 Security Signals Analysis",
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            hasFeatures
                ? "Canonical UCI ML benchmark indicators (${featureDict.length}/30 extracted)"
                : "30 UCI security indicators evaluated",
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          children: [
            const Divider(color: AppColors.border, height: 24),
            if (!hasFeatures)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  "All 30 security features were computed on pure CPU by the TitanShield model.",
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              )
            else
              ...ScanModel.featureGroups.entries.map((group) {
                final groupName = group.key;
                final featureKeys = group.value;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 6),
                      child: Text(
                        groupName.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                    ...featureKeys.map((key) {
                      final val = featureDict[key];
                      final meaning = ScanModel.getFeatureMeaning(val);

                      Color badgeColor = AppColors.safeGreen;
                      if (val == -1) {
                        badgeColor = AppColors.dangerRed;
                      } else if (val == 0) {
                        badgeColor = AppColors.warningAmber;
                      }

                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border.withOpacity(0.5)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                key,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: badgeColor.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: badgeColor.withOpacity(0.5)),
                              ),
                              child: Text(
                                val != null ? "$val" : "N/A",
                                style: TextStyle(
                                  color: badgeColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 4,
                              child: Text(
                                meaning,
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  color: badgeColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                  ],
                );
              }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isLink = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: isLink ? AppColors.primary : AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
