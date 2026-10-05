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

/// AI-Assisted FIR Draft Screen
/// Sole document export center in TitanShield. Fulfills Parts 8, 9, 10, 11, 12, 13, 21, 37.
class AiFirDraftScreen extends StatefulWidget {
  final String complaintId;
  final String? existingDraftId;
  final ScanModel? scan;
  final FirDraftModel? initialDraft;

  const AiFirDraftScreen({
    super.key,
    required this.complaintId,
    this.existingDraftId,
    this.scan,
    this.initialDraft,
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
    if (widget.initialDraft != null) {
      firDraft = widget.initialDraft;
      _contentController.text = widget.initialDraft!.firContent;
      isLoading = false;
    } else {
      _generateOrLoadDraft();
    }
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

  ScanModel _resolveScan() {
    if (widget.scan != null) return widget.scan!;
    if (ScanRepository.instance.scans.isNotEmpty) {
      return ScanRepository.instance.scans.first;
    }
    return ScanModel(
      id: firDraft?.id ?? 'TS-CASE',
      url: "https://titanshield.incident/case-${widget.complaintId}",
      normalizedUrl: "https://titanshield.incident/case-${widget.complaintId}",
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
      timestamp: firDraft?.createdAt ?? DateTime.now().toIso8601String(),
      scanSource: 'complaint',
      sourceType: 'manual',
    );
  }

  void _downloadPdf() {
    if (firDraft == null) return;
    final scan = _resolveScan();
    SecureDocumentExporter.downloadPdf(
      context: context,
      scan: scan,
      firDraft: firDraft,
    );
  }

  void _sharePdf() {
    if (firDraft == null) return;
    final scan = _resolveScan();
    SecureDocumentExporter.sharePdf(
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
                                  Expanded(
                                    child: Text(
                                      isEditing ? "Editing FIR Content" : "FIR Draft Document",
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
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
                        const SizedBox(height: 20),

                        // DOCUMENTS & EVIDENCE Section (Part 9 & Part 37)
                        CyberCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: const [
                                  Icon(Icons.folder_shared_outlined, color: AppColors.primary, size: 20),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      "DOCUMENTS & EVIDENCE",
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(color: AppColors.border, height: 16),
                              const Text(
                                "Secure export requires device authentication (fingerprint, face, PIN, or password).",
                                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                              ),
                              const SizedBox(height: 14),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  // Breakpoint: Stack vertically on phones where width < 420 to prevent RenderFlex overflow
                                  final isStacked = constraints.maxWidth < 420;
                                  if (isStacked) {
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        NeonButton(
                                          text: "🔒 DOWNLOAD PDF",
                                          icon: Icons.download_rounded,
                                          color: AppColors.primaryNeon,
                                          onPressed: _downloadPdf,
                                        ),
                                        const SizedBox(height: 12),
                                        NeonButton(
                                          text: "🔒 SHARE PDF",
                                          icon: Icons.share_rounded,
                                          isOutlined: true,
                                          onPressed: _sharePdf,
                                        ),
                                      ],
                                    );
                                  } else {
                                    return Row(
                                      children: [
                                        Expanded(
                                          child: NeonButton(
                                            text: "🔒 DOWNLOAD PDF",
                                            icon: Icons.download_rounded,
                                            color: AppColors.primaryNeon,
                                            onPressed: _downloadPdf,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: NeonButton(
                                            text: "🔒 SHARE PDF",
                                            icon: Icons.share_rounded,
                                            isOutlined: true,
                                            onPressed: _sharePdf,
                                          ),
                                        ),
                                      ],
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Action Buttons
                        NeonButton(
                          text: "COPY COMPLETE FIR DRAFT",
                          icon: Icons.copy,
                          onPressed: _copyDraft,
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
