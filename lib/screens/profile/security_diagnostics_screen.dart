import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../services/sms_protection_service.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/neon_button.dart';

class SecurityDiagnosticsScreen extends StatefulWidget {
  const SecurityDiagnosticsScreen({super.key});

  @override
  State<SecurityDiagnosticsScreen> createState() => _SecurityDiagnosticsScreenState();
}

class _SecurityDiagnosticsScreenState extends State<SecurityDiagnosticsScreen> {
  bool isLoading = true;
  bool isRunningDiagnostic = false;

  bool isListenerConnected = false;
  bool isAccessGranted = false;
  String defaultMessagingPackage = "Unknown";
  Map<String, dynamic> nativeDiag = {};
  Map<String, dynamic>? protectionDiagResults;

  @override
  void initState() {
    super.initState();
    _refreshDiagnostics();
  }

  Future<void> _refreshDiagnostics() async {
    setState(() => isLoading = true);
    final connected = await SmsProtectionService.isNotificationListenerConnected();
    final access = await SmsProtectionService.isNotificationAccessGranted();
    final pkg = await SmsProtectionService.getDefaultSmsPackage();
    final native = await SmsProtectionService.getNativeDiagnostics();

    if (!mounted) return;
    setState(() {
      isListenerConnected = connected;
      isAccessGranted = access;
      defaultMessagingPackage = pkg;
      nativeDiag = native;
      isLoading = false;
    });
  }

  Future<void> _runProtectionDiagnostic() async {
    setState(() => isRunningDiagnostic = true);
    final results = await SmsProtectionService.runProtectionDiagnostic();
    if (!mounted) return;
    setState(() {
      protectionDiagResults = results;
      isRunningDiagnostic = false;
    });
    await _refreshDiagnostics();
  }

  @override
  Widget build(BuildContext context) {
    final lastReceived = SmsProtectionService.lastDiagnostics['lastNotificationReceived'] ??
        (nativeDiag['timestamp'] != null
            ? DateTime.fromMillisecondsSinceEpoch(nativeDiag['timestamp'] as int).toIso8601String()
            : "None recorded");
    final lastPackage = SmsProtectionService.lastDiagnostics['lastNotificationPackage'] ??
        nativeDiag['packageName'] ??
        "None";
    final containsUrl = SmsProtectionService.lastDiagnostics['lastNotificationContainsUrl'] == true ||
        nativeDiag['containsUrl'] == true;
    final lastExtractedUrl = SmsProtectionService.lastDiagnostics['lastExtractedUrl'] ??
        nativeDiag['lastExtractedUrl'] ??
        "None";
    final lastScanStatus = SmsProtectionService.lastDiagnostics['lastScanStatus'] ?? "IDLE";
    final lastBackendResult = SmsProtectionService.lastDiagnostics['lastBackendResult'] ?? "N/A";
    final lastError = SmsProtectionService.lastDiagnostics['lastError'] ??
        nativeDiag['lastError'] ??
        "None";

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Security Diagnostics"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshDiagnostics,
            tooltip: "Refresh Diagnostics",
          ),
        ],
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Banner
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: const [
                          Icon(Icons.developer_mode, color: AppColors.primary, size: 22),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "Physical Device Protection & Pipeline Diagnostics (Developer Mode)",
                              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Service Status Card
                    CyberCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Service & OS Status",
                            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                          const Divider(color: AppColors.border, height: 18),
                          _buildDiagRow(
                            "Notification Listener:",
                            isListenerConnected ? "CONNECTED" : "DISCONNECTED",
                            isListenerConnected ? AppColors.safeGreen : AppColors.dangerRed,
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Notification Access:",
                            isAccessGranted ? "GRANTED" : "NOT GRANTED",
                            isAccessGranted ? AppColors.safeGreen : AppColors.dangerRed,
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Default Messaging Package:",
                            defaultMessagingPackage,
                            defaultMessagingPackage != "Unknown" ? AppColors.primaryNeon : AppColors.warningAmber,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Last Notification Inspection Card (Privacy Safe)
                    CyberCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Last Interception Telemetry",
                            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                          const Divider(color: AppColors.border, height: 18),
                          _buildDiagRow("Last Notification Received:", lastReceived, Colors.white70),
                          const SizedBox(height: 8),
                          _buildDiagRow("Last Notification Package:", lastPackage, AppColors.textPrimary),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Last Contains URL:",
                            containsUrl ? "YES" : "NO",
                            containsUrl ? AppColors.safeGreen : AppColors.textMuted,
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow("Last Extracted URL:", lastExtractedUrl, AppColors.primaryNeon),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Last Scan Status:",
                            lastScanStatus,
                            lastScanStatus == 'SUCCESS'
                                ? AppColors.safeGreen
                                : (lastScanStatus == 'QUEUED' ? AppColors.warningAmber : AppColors.textPrimary),
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow("Last Backend Result:", lastBackendResult, Colors.white),
                          const SizedBox(height: 8),
                          _buildDiagRow("Last Error:", lastError, lastError != "None" ? AppColors.dangerRed : AppColors.safeGreen),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Protection Diagnostic Results if run
                    if (protectionDiagResults != null) ...[
                      CyberCard(
                        borderColor: AppColors.primary,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: const [
                                Text(
                                  "6-Point Protection Diagnostic Report",
                                  style: TextStyle(color: AppColors.primaryNeon, fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                                Icon(Icons.verified, color: AppColors.safeGreen, size: 18),
                              ],
                            ),
                            const Divider(color: AppColors.border, height: 18),
                            _buildDiagRow(
                              "1. Notification Permission:",
                              protectionDiagResults!['notificationAccessGranted'] == true ? "PASS" : "FAIL",
                              protectionDiagResults!['notificationAccessGranted'] == true ? AppColors.safeGreen : AppColors.dangerRed,
                            ),
                            const SizedBox(height: 6),
                            _buildDiagRow(
                              "2. Listener Connection:",
                              protectionDiagResults!['notificationListenerConnected'] == true ? "CONNECTED" : "DISCONNECTED",
                              protectionDiagResults!['notificationListenerConnected'] == true ? AppColors.safeGreen : AppColors.dangerRed,
                            ),
                            const SizedBox(height: 6),
                            _buildDiagRow(
                              "3. Default Messaging App:",
                              protectionDiagResults!['defaultMessagingPackage'] ?? "Unknown",
                              AppColors.primaryNeon,
                            ),
                            const SizedBox(height: 6),
                            _buildDiagRow(
                              "4. Firebase Auth Available:",
                              protectionDiagResults!['firebaseAuthAvailable'] == true ? "AUTH_AVAILABLE" : "AUTH_UNAVAILABLE",
                              protectionDiagResults!['firebaseAuthAvailable'] == true ? AppColors.safeGreen : AppColors.warningAmber,
                            ),
                            const SizedBox(height: 6),
                            _buildDiagRow(
                              "5. Backend Reachability:",
                              "${protectionDiagResults!['backendStatus']} (${protectionDiagResults!['backendReachable'] == true ? 'OK' : 'OFFLINE'})",
                              protectionDiagResults!['backendReachable'] == true ? AppColors.safeGreen : AppColors.dangerRed,
                            ),
                            const SizedBox(height: 6),
                            _buildDiagRow(
                              "6. Notification Capability:",
                              protectionDiagResults!['notificationPostingAvailable'] == true ? "ENABLED" : "DISABLED",
                              protectionDiagResults!['notificationPostingAvailable'] == true ? AppColors.safeGreen : AppColors.warningAmber,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Action Buttons (Part 29: Developer-only Run Protection Diagnostic)
                    NeonButton(
                      text: "RUN PROTECTION DIAGNOSTIC",
                      icon: Icons.speed,
                      isLoading: isRunningDiagnostic,
                      onPressed: _runProtectionDiagnostic,
                    ),

                    const SizedBox(height: 10),

                    if (!isAccessGranted) ...[
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.warningAmber),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        icon: const Icon(Icons.settings, color: AppColors.warningAmber),
                        label: const Text(
                          "Enable Notification Access",
                          style: TextStyle(color: AppColors.warningAmber, fontWeight: FontWeight.bold),
                        ),
                        onPressed: () async {
                          await SmsProtectionService.openNotificationAccessSettings();
                          Future.delayed(const Duration(seconds: 1), _refreshDiagnostics);
                        },
                      ),
                      const SizedBox(height: 10),
                    ],

                    const Text(
                      "Note: Sensitive message contents and private credentials are never logged or stored. Only metadata and links are evaluated.",
                      style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildDiagRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: valueColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}
