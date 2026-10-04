import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../models/evidence_model.dart';
import '../../services/api_service.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/neon_button.dart';
import '../../widgets/risk_badge.dart';
import '../complaint/report_complaint_screen.dart';

class EvidenceCenterScreen extends StatefulWidget {
  const EvidenceCenterScreen({super.key});

  @override
  State<EvidenceCenterScreen> createState() => _EvidenceCenterScreenState();
}

class _EvidenceCenterScreenState extends State<EvidenceCenterScreen> {
  List<EvidenceModel> evidenceList = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEvidence();
  }

  Future<void> _loadEvidence() async {
    setState(() {
      isLoading = true;
    });

    try {
      final list = await ApiService.getEvidence();
      if (mounted) {
        setState(() {
          evidenceList = list;
          isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteEvidence(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBgElevated,
        title: const Text("Delete Evidence", style: TextStyle(color: Colors.white)),
        content: const Text(
          "Are you sure you want to remove this digital evidence record?",
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.dangerRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ApiService.deleteEvidence(id);
      _loadEvidence();
    }
  }

  void _showAddManualEvidenceDialog() {
    final urlController = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBgElevated,
        title: const Text("Preserve New Evidence", style: TextStyle(color: Colors.white)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: urlController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: "Suspicious URL",
                  hintText: "https://suspicious-link.com",
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: notesController,
                maxLines: 3,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: "Evidence Notes",
                  hintText: "E.g. Received via SMS asking for OTP",
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              if (urlController.text.trim().isNotEmpty) {
                final ev = EvidenceModel(
                  id: '',
                  url: urlController.text.trim(),
                  riskLevel: "High",
                  riskScore: 85,
                  source: "Manual Preservation",
                  notes: notesController.text.trim(),
                  createdAt: DateTime.now().toIso8601String(),
                );
                final nav = Navigator.of(ctx);
                await ApiService.saveEvidence(ev);
                if (mounted) {
                  nav.pop();
                  _loadEvidence();
                }
              }
            },
            child: const Text("Preserve"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Digital Evidence Vault"),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
            onPressed: _showAddManualEvidenceDialog,
            tooltip: "Add Evidence",
          ),
        ],
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : evidenceList.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primary.withValues(alpha: 0.1),
                            ),
                            child: const Icon(Icons.folder_special, size: 60, color: AppColors.primary),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            "Evidence Vault Empty",
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Save threats from URL scans or add manual incident records to prepare cybercrime complaints.",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                          const SizedBox(height: 24),
                          NeonButton(
                            text: "Add Manual Evidence",
                            icon: Icons.add,
                            onPressed: _showAddManualEvidenceDialog,
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadEvidence,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(18),
                      itemCount: evidenceList.length,
                      itemBuilder: (context, index) {
                        final ev = evidenceList[index];
                        return CyberCard(
                          borderColor: AppColors.dangerRed.withValues(alpha: 0.4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.security_update_warning, color: AppColors.dangerRed, size: 22),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      "Evidence #${ev.id.length > 8 ? ev.id.substring(0, 8) : ev.id}",
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  RiskBadge(level: ev.riskLevel, score: ev.riskScore, isCompact: true),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: AppColors.dangerRed, size: 20),
                                    onPressed: () => _deleteEvidence(ev.id),
                                    tooltip: "Delete record",
                                  ),
                                ],
                              ),
                              const Divider(color: AppColors.border, height: 16),
                              Text(
                                ev.url,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (ev.notes != null && ev.notes!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  "Notes: ${ev.notes!}",
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Source: ${ev.source}",
                                    style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                                  ),
                                  Text(
                                    ev.createdAt.length >= 16 ? ev.createdAt.substring(0, 16).replaceAll('T', ' ') : '',
                                    style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              NeonButton(
                                text: "File Cybercrime Complaint",
                                icon: Icons.gavel,
                                color: AppColors.dangerRed,
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ReportComplaintScreen(
                                        initialUrl: ev.url,
                                        evidenceId: ev.id,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
      ),
    );
  }
}
