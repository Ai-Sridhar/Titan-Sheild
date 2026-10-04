import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/colors.dart';
import '../../models/scan_model.dart';
import '../../services/auth_service.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/risk_badge.dart';
import '../../widgets/server_status_banner.dart';
import '../scan/manual_scan_screen.dart';
import '../alerts/alerts_screen.dart';
import '../complaint/report_complaint_screen.dart';
import '../../repositories/scan_repository.dart';
import '../../services/sms_protection_service.dart';
import '../scan/threat_details_screen.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> with WidgetsBindingObserver {
  String userName = "Protected User";
  List<ScanModel> recentScans = [];
  bool isLoading = true;

  int totalScans = 0;
  int threatsDetected = 0;
  int safeLinks = 0;
  int activeCases = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ScanRepository.instance.addListener(_syncFromRepository);

    // Initialize SMS Protection Service
    SmsProtectionService.init();

    // Initial load
    _loadDashboardData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ScanRepository.instance.removeListener(_syncFromRepository);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Auto-synchronize when returning from background after an SMS scan (Part 3 & Part 22)
      ScanRepository.instance.refresh();
      SmsProtectionService.drainNativePendingQueue();
    }
  }

  void _syncFromRepository() {
    if (!mounted) return;
    final repo = ScanRepository.instance;
    setState(() {
      recentScans = repo.scans;
      totalScans = repo.totalScans;
      threatsDetected = repo.threatCount;
      safeLinks = repo.safeCount;
      activeCases = repo.activeCases;
      isLoading = repo.isLoading && repo.scans.isEmpty;
    });
  }

  Future<void> _loadDashboardData() async {
    setState(() => isLoading = true);

    try {
      final userProfile = await AuthService.getCurrentUserProfile();
      if (mounted && userProfile != null) {
        setState(() => userName = userProfile.fullName);
      }

      await ScanRepository.instance.refresh();
      _syncFromRepository();
    } catch (e) {
      debugPrint('[Dashboard] Error loading data: $e');
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasActiveThreats = threatsDetected > 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withOpacity(0.15),
              ),
              child: const Icon(Icons.security, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  AppConstants.appName,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  AppConstants.appTagline,
                  style: TextStyle(
                    color: AppColors.primaryNeon,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.primary),
            onPressed: _loadDashboardData,
            tooltip: "Refresh Dashboard",
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Server Status Indicator
              const ServerStatusBanner(),

              // Welcome User Header
              Text(
                "Welcome back, $userName",
                style: const TextStyle(
                  color: AppColors.primaryNeon,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),

              // Primary Security Status Card
              CyberCard(
                borderColor: hasActiveThreats ? AppColors.dangerRed : AppColors.safeGreen,
                backgroundColor: AppColors.cardBgElevated,
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (hasActiveThreats ? AppColors.dangerRed : AppColors.safeGreen).withOpacity(0.15),
                      ),
                      child: Icon(
                        hasActiveThreats ? Icons.warning_amber_rounded : Icons.verified_user_rounded,
                        size: 38,
                        color: hasActiveThreats ? AppColors.dangerRed : AppColors.safeGreen,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasActiveThreats ? "Attention Required" : "You're Protected",
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            hasActiveThreats
                                ? "$threatsDetected potential threat(s) intercepted."
                                : "AI URL interception & notification shield active.",
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Metrics Grid (4 Counters)
              Row(
                children: [
                  Expanded(
                    child: _buildMetricTile(
                      label: "Total Scans",
                      value: "$totalScans",
                      icon: Icons.search,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricTile(
                      label: "Threats Found",
                      value: "$threatsDetected",
                      icon: Icons.gpp_bad,
                      color: AppColors.dangerRed,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricTile(
                      label: "Safe Links",
                      value: "$safeLinks",
                      icon: Icons.check_circle_outline,
                      color: AppColors.safeGreen,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricTile(
                      label: "Active Cases",
                      value: "$activeCases",
                      icon: Icons.folder_open,
                      color: AppColors.warningAmber,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Quick Actions Section
              const Text(
                "Quick Actions",
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _buildActionButton(
                      title: "Scan URL",
                      icon: Icons.qr_code_scanner,
                      color: AppColors.primary,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ManualScanScreen()),
                        );
                        _loadDashboardData();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildActionButton(
                      title: "Live Alerts",
                      icon: Icons.notifications_active,
                      color: AppColors.accentCyan,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AlertsScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildActionButton(
                      title: "Report Scam",
                      icon: Icons.report_problem,
                      color: AppColors.dangerRed,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ReportComplaintScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 26),

              // Recent Live Detections Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Recent Detections",
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (recentScans.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AlertsScreen()),
                        );
                      },
                      child: const Text("View All", style: TextStyle(color: AppColors.primary)),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              if (isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(28.0),
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (recentScans.isEmpty)
                CyberCard(
                  padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
                  child: Column(
                    children: const [
                      Icon(Icons.shield_outlined, size: 48, color: AppColors.textMuted),
                      SizedBox(height: 12),
                      Text(
                        "No scans yet",
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Scan your first URL to start building your security history.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                )
              else
                ...recentScans.take(5).map((scan) => _buildScanItem(scan)),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return CyberCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      borderColor: color.withOpacity(0.3),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
    );
  }

  Widget _buildActionButton({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return CyberCard(
      onTap: onTap,
      borderColor: color.withOpacity(0.35),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScanItem(ScanModel scan) {
    final isPhish = scan.isPhishing || scan.riskScore >= 70;
    final isSuspicious = !isPhish && scan.riskScore >= 35;
    final isMessaging = scan.isMessaging;

    final statusColor = isPhish
        ? AppColors.dangerRed
        : (isSuspicious ? AppColors.warningAmber : AppColors.safeGreen);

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
      borderColor: statusColor.withValues(alpha: 0.4),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: statusColor.withValues(alpha: 0.15),
            ),
            child: Icon(
              isPhish
                  ? Icons.warning_rounded
                  : (isSuspicious ? Icons.info_outline : Icons.check_circle_outline),
              color: statusColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  scan.url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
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
                        child: Text(
                          scan.domain.isNotEmpty ? scan.domain : "Direct URL",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text("•", style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      scan.timestamp.length >= 16 ? scan.timestamp.substring(11, 16) : "Just now",
                      maxLines: 1,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          RiskBadge(level: scan.riskLevel, score: scan.riskScore, isCompact: true),
        ],
      ),
    );
  }
}
