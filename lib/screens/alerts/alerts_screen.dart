import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../models/scan_model.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/risk_badge.dart';
import '../complaint/report_complaint_screen.dart';
import '../../repositories/scan_repository.dart';
import '../scan/threat_details_screen.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  List<ScanModel> allScans = [];
  bool isLoading = true;
  String selectedFilter = "All";

  @override
  void initState() {
    super.initState();
    ScanRepository.instance.addListener(_syncFromRepository);
    _loadAlerts();
  }

  @override
  void dispose() {
    ScanRepository.instance.removeListener(_syncFromRepository);
    super.dispose();
  }

  void _syncFromRepository() {
    if (!mounted) return;
    setState(() {
      allScans = ScanRepository.instance.scans;
      isLoading = ScanRepository.instance.isLoading && allScans.isEmpty;
    });
  }

  Future<void> _loadAlerts() async {
    setState(() => isLoading = true);
    await ScanRepository.instance.refresh();
    _syncFromRepository();
  }

  List<ScanModel> get filteredScans {
    if (selectedFilter == "Threats") {
      return allScans.where((s) => s.isPhishing || s.riskScore >= 35).toList();
    } else if (selectedFilter == "Critical") {
      return allScans.where((s) => s.riskLevel == "Critical" || s.isPhishing).toList();
    } else if (selectedFilter == "Safe") {
      return allScans.where((s) => !s.isPhishing && s.riskScore < 35).toList();
    }
    return allScans;
  }

  @override
  Widget build(BuildContext context) {
    final list = filteredScans;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Threat Alerts Feed"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAlerts,
            tooltip: "Refresh Feed",
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Filter Chips
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  _buildFilterChip("All"),
                  const SizedBox(width: 8),
                  _buildFilterChip("Threats"),
                  const SizedBox(width: 8),
                  _buildFilterChip("Critical"),
                  const SizedBox(width: 8),
                  _buildFilterChip("Safe"),
                ],
              ),
            ),

            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : list.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.notifications_off_outlined, size: 54, color: AppColors.textMuted),
                              SizedBox(height: 14),
                              Text(
                                "No Alerts in this Category",
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                "Incoming notification links and scans will appear here.",
                                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadAlerts,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                            itemCount: list.length,
                            itemBuilder: (context, index) {
                              final scan = list[index];
                              final isThreat = scan.isPhishing || scan.riskScore >= 35;
                              final color = isThreat ? AppColors.dangerRed : AppColors.safeGreen;

                              final isMessaging = scan.isMessaging;
                              final sourceLabel = scan.sourceDisplayLabel;
                              final senderText = scan.sender != null && scan.sender!.isNotEmpty
                                  ? "$sourceLabel • ${scan.sender}"
                                  : sourceLabel;

                              return CyberCard(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => ThreatDetailsScreen(scan: scan)),
                                  );
                                },
                                borderColor: color.withValues(alpha: 0.4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          isThreat ? Icons.warning_rounded : Icons.check_circle_outline,
                                          color: color,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            isThreat ? "THREAT DETECTED" : "VERIFIED SAFE",
                                            style: TextStyle(
                                              color: color,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                        RiskBadge(level: scan.riskLevel, score: scan.riskScore, isCompact: true),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      scan.url,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        if (isMessaging) ...[
                                          Flexible(
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                              decoration: BoxDecoration(
                                                color: AppColors.primary.withValues(alpha: 0.15),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.chat_bubble_outline, size: 10, color: AppColors.primary),
                                                  const SizedBox(width: 3),
                                                  Flexible(
                                                    child: Text(
                                                      senderText,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color: AppColors.primary,
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Text("•", style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
                                          const SizedBox(width: 4),
                                        ] else ...[
                                          Flexible(
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                              decoration: BoxDecoration(
                                                color: AppColors.surface,
                                                borderRadius: BorderRadius.circular(4),
                                                border: Border.all(color: AppColors.border),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: const [
                                                  Icon(Icons.search, size: 10, color: AppColors.textMuted),
                                                  SizedBox(width: 3),
                                                  Text(
                                                    "Manual Scan",
                                                    style: TextStyle(color: AppColors.textMuted, fontSize: 10),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Text("•", style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
                                          const SizedBox(width: 4),
                                        ],
                                        Text(
                                          scan.timestamp.length >= 16 ? scan.timestamp.substring(0, 16).replaceAll('T', ' ') : '',
                                          maxLines: 1,
                                          style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                                        ),
                                      ],
                                    ),
                                    if (isThreat) ...[
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          TextButton.icon(
                                            icon: const Icon(Icons.report, size: 16, color: AppColors.dangerRed),
                                            label: const Text(
                                              "Report",
                                              style: TextStyle(color: AppColors.dangerRed, fontSize: 12),
                                            ),
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) => ReportComplaintScreen(initialUrl: scan.url),
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(width: 6),
                                          TextButton.icon(
                                            icon: const Icon(Icons.visibility, size: 16, color: AppColors.primary),
                                            label: const Text(
                                              "Inspect",
                                              style: TextStyle(color: AppColors.primary, fontSize: 12),
                                            ),
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) => ThreatDetailsScreen(scan: scan),
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = selectedFilter == label;
    return InkWell(
      onTap: () {
        setState(() {
          selectedFilter = label;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : AppColors.textSecondary,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
