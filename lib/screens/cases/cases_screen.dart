import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../models/case_model.dart';
import '../../services/api_service.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/neon_button.dart';
import '../complaint/report_complaint_screen.dart';
import '../fir/ai_fir_draft_screen.dart';

class CasesScreen extends StatefulWidget {
  const CasesScreen({super.key});

  @override
  State<CasesScreen> createState() => _CasesScreenState();
}

class _CasesScreenState extends State<CasesScreen> {
  List<CaseModel> cases = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCases();
  }

  Future<void> _loadCases() async {
    setState(() {
      isLoading = true;
    });

    try {
      final list = await ApiService.getCases();
      if (mounted) {
        setState(() {
          cases = list;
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

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'resolved':
      case 'closed':
        return AppColors.safeGreen;
      case 'ready for submission':
      case 'submitted':
        return AppColors.primary;
      case 'under review':
      case 'in progress':
        return AppColors.warningAmber;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Incident Cases & Tracking"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCases,
            tooltip: "Refresh Cases",
          ),
        ],
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : cases.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.folder_shared_outlined, size: 60, color: AppColors.textMuted),
                          const SizedBox(height: 18),
                          const Text(
                            "No Incident Cases Tracked",
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            "When you report a cybercrime complaint or preserve evidence, it is automatically logged into the Case Manager.",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                          const SizedBox(height: 24),
                          NeonButton(
                            text: "File a Cybercrime Report",
                            icon: Icons.add,
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ReportComplaintScreen()),
                              );
                              _loadCases();
                            },
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadCases,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(18),
                      itemCount: cases.length,
                      itemBuilder: (context, index) {
                        final c = cases[index];
                        final stColor = _statusColor(c.status);

                        return CyberCard(
                          borderColor: stColor.withOpacity(0.4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: stColor.withOpacity(0.15),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(Icons.folder, color: stColor, size: 20),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      c.title,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: stColor.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: stColor),
                                    ),
                                    child: Text(
                                      c.status.toUpperCase(),
                                      style: TextStyle(
                                        color: stColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(color: AppColors.border, height: 20),

                              Row(
                                children: [
                                  _buildInfoCol("Case ID", "#${c.id.length > 8 ? c.id.substring(0, 8) : c.id}"),
                                  _buildInfoCol("Category", c.category),
                                  _buildInfoCol("Loss", "₹${c.lossAmount.toStringAsFixed(0)}"),
                                ],
                              ),
                              const SizedBox(height: 12),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Logged: ${c.createdAt.length >= 10 ? c.createdAt.substring(0, 10) : 'Recent'}",
                                    style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                                  ),
                                  TextButton.icon(
                                    icon: const Icon(Icons.auto_awesome, size: 16, color: AppColors.primary),
                                    label: const Text(
                                      "View AI FIR Draft",
                                      style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.bold),
                                    ),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => AiFirDraftScreen(complaintId: c.complaintId),
                                        ),
                                      );
                                    },
                                  ),
                                ],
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

  Widget _buildInfoCol(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
