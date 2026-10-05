import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/colors.dart';
import '../../models/fir_model.dart';
import '../../models/scan_model.dart';
import '../../repositories/scan_repository.dart';
import '../../services/api_service.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/neon_button.dart';
import '../../widgets/secure_document_exporter.dart';

class AiFirDraftScreen extends StatefulWidget {
  final String complaintId;
  final String? existingDraftId;

  const AiFirDraftScreen({
    super.key,
    required this.complaintId,
    this.existingDraftId,
  });

  @override
  State<AiFirDraftScreen> createState() => _AiFirDraftScreenState();
}

class _AiFirDraftScreenState extends State<AiFirDraftScreen> {
  FirDraftModel? firDraft;
  bool isLoading = true;
  bool isEditing = false;
  final TextEditingController _contentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _generateOrLoadDraft();
  }

  Future<void> _generateOrLoadDraft() async {
    setState(() {
      isLoading = true;
    });

    try {
      final draft = await ApiService.generateFirDraft(widget.complaintId);
      if (mounted) {
        setState(() {
          firDraft = draft;
          _contentController.text = draft.firContent;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to generate draft: $e")),
        );
      }
    }
  }

  void _copyDraft() {
    Clipboard.setData(ClipboardData(text: _contentController.text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("AI FIR Draft copied to clipboard! Ready for submission."),
        backgroundColor: AppColors.safeGreen,
      ),
    );
  }

  void _downloadDocuments() {
    if (firDraft == null) return;
    ScanModel? scan;
    if (ScanRepository.instance.scans.isNotEmpty) {
      scan = ScanRepository.instance.scans.first;
    }
    scan ??= ScanModel(
      id: firDraft!.id,
      url: "https://titanshield.incident/case-${firDraft!.complaintId}",
      normalizedUrl: "https://titanshield.incident/case-${firDraft!.complaintId}",
      domain: "titanshield.incident",
      prediction: 'phishing',
      label: 'Phishing',
      confidence: 0.95,
      riskScore: 90,
      riskLevel: 'High',
      isPhishing: true,
      modelVersion: '1.0.0',
      featuresUsed: 30,
      indicators: ['AI FIR Complaint Record'],
      highlights: [],
      timestamp: firDraft!.createdAt,
      scanSource: 'complaint',
      sourceType: 'manual',
    );

    SecureDocumentExporter.exportReport(
      context: context,
      scan: scan,
      firDraft: firDraft,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("AI-Assisted FIR Draft"),
        actions: [
          IconButton(
            icon: Icon(isEditing ? Icons.check : Icons.edit),
            onPressed: () {
              setState(() {
                isEditing = !isEditing;
              });
              if (!isEditing) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Draft edits updated locally.")),
                );
              }
            },
            tooltip: isEditing ? "Save Edits" : "Edit Draft",
          ),
          IconButton(
            icon: const Icon(Icons.copy),
            onPressed: _copyDraft,
            tooltip: "Copy Draft",
          ),
        ],
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 18),
                    Text(
                      "Synthesizing Legal Cybercrime FIR Draft...",
                      style: TextStyle(color: AppColors.primaryNeon, fontSize: 14),
                    ),
                    SizedBox(height: 6),
                    Text(
                      "Formulating IT Act Section 66D & IPC provisions",
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              )
            : firDraft == null
                ? const Center(
                    child: Text(
                      "Failed to generate FIR Draft",
                      style: TextStyle(color: Colors.white),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Prominent AI Disclaimer Card
                        CyberCard(
                          borderColor: AppColors.warningAmber,
                          backgroundColor: AppColors.warningAmber.withOpacity(0.08),
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline, color: AppColors.warningAmber, size: 24),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "AI-Assisted Draft — Review Before Submission",
                                      style: TextStyle(
                                        color: AppColors.warningAmber,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      firDraft!.disclaimer,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Statutory Provisions Invoked
                        CyberCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                Row(
                                children: const [
                                  Icon(Icons.gavel, color: AppColors.primary, size: 18),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      "Applicable Legal Provisions",
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ...firDraft!.sectionsInvoked.map(
                                (sec) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text("• ", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                                      Expanded(
                                        child: Text(
                                          sec,
                                          style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // FIR Content Editor / Viewer
                        CyberCard(
                          padding: const EdgeInsets.all(16),
                          borderColor: isEditing ? AppColors.primary : AppColors.border,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    isEditing ? "Editing FIR Content" : "FIR Draft Document",
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      isEditing ? "EDIT MODE" : "VIEW ONLY",
                                      style: TextStyle(
                                        color: isEditing ? AppColors.primary : AppColors.textMuted,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              TextField(
                                controller: _contentController,
                                readOnly: !isEditing,
                                maxLines: null,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 12,
                                  fontFamily: 'monospace',
                                  height: 1.4,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Action Buttons
                        NeonButton(
                          text: "COPY COMPLETE FIR DRAFT",
                          icon: Icons.copy,
                          onPressed: _copyDraft,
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
                          text: "Done / Back to Dashboard",
                          isOutlined: true,
                          onPressed: () {
                            Navigator.popUntil(context, (route) => route.isFirst);
                          },
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
      ),
    );
  }
}
