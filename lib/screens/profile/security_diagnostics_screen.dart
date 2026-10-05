import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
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
  int pendingQueueCount = 0;
  bool isBatteryOptimizationIgnored = false;
  bool isBackendReachable = false;
  bool isAuthReady = false;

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
    final queue = await SmsProtectionService.getPendingQueueCount();
    final batteryIgnored = await SmsProtectionService.isBatteryOptimizationIgnored();
    final native = await SmsProtectionService.getNativeDiagnostics();

    bool backendOk = false;
    try {
      final health = await ApiService.checkHealth();
      backendOk = (health['status'] == 'healthy' || health['status'] == 'ok' || health['model_loaded'] == true);
    } catch (_) {}

    final authOk = AuthService.currentUser != null;

    if (!mounted) return;
    setState(() {
      isListenerConnected = connected;
      isAccessGranted = access;
      defaultMessagingPackage = pkg;
      pendingQueueCount = queue;
      isBatteryOptimizationIgnored = batteryIgnored;
      isBackendReachable = backendOk;
      isAuthReady = authOk;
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

  String get backgroundProtectionState {
    if (isAccessGranted && isListenerConnected && isBackendReachable && isAuthReady) {
      return "ACTIVE";
    }
    if (isAccessGranted && isListenerConnected) {
      return "DEGRADED";
    }
    return "DISCONNECTED";
  }

  Color get backgroundProtectionColor {
    switch (backgroundProtectionState) {
      case "ACTIVE":
        return AppColors.safeGreen;
      case "DEGRADED":
        return AppColors.warningAmber;
      default:
        return AppColors.dangerRed;
    }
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

    // Telemetry from native background engine
    final lastUrlDetectionTs = nativeDiag['lastUrlDetectionTimestamp'] as int?;
    final lastUrlDetection = lastUrlDetectionTs != null && lastUrlDetectionTs > 0
        ? DateTime.fromMillisecondsSinceEpoch(lastUrlDetectionTs).toIso8601String()
        : (containsUrl ? lastReceived : "None recorded");

    final rawScanStatus = nativeDiag['lastScanStatus'] as String? ??
        SmsProtectionService.lastDiagnostics['lastScanStatus'] ??
        "IDLE";

    final lastScanDisplay = rawScanStatus.toUpperCase().contains("SUCCESS")
        ? "Success"
        : (rawScanStatus.toUpperCase().contains("FAIL") || rawScanStatus.toUpperCase().contains("ERROR")
            ? "Failed"
            : (rawScanStatus.toUpperCase().contains("QUEUED") ? "Queued" : "IDLE"));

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
                          Icon(Icons.shield_outlined, color: AppColors.primary, size: 22),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "TitanShield True Background Protection Engine",
                              style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Primary Background Protection State Card (Part 19)
                    CyberCard(
                      borderColor: backgroundProtectionColor,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Background Protection:",
                                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: backgroundProtectionColor.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: backgroundProtectionColor),
                                ),
                                child: Text(
                                  backgroundProtectionState,
                                  style: TextStyle(
                                    color: backgroundProtectionColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(color: AppColors.border, height: 20),
                          _buildDiagRow(
                            "Notification Listener:",
                            isListenerConnected ? "Connected" : "Disconnected",
                            isListenerConnected ? AppColors.safeGreen : AppColors.dangerRed,
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Default Messaging App:",
                            defaultMessagingPackage,
                            defaultMessagingPackage != "Unknown" ? AppColors.primaryNeon : AppColors.warningAmber,
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Backend:",
                            isBackendReachable ? "Reachable" : "Unreachable",
                            isBackendReachable ? AppColors.safeGreen : AppColors.dangerRed,
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Authentication:",
                            isAuthReady ? "Ready" : "Unavailable",
                            isAuthReady ? AppColors.safeGreen : AppColors.warningAmber,
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Pending Queue:",
                            "$pendingQueueCount",
                            pendingQueueCount == 0 ? AppColors.safeGreen : AppColors.warningAmber,
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Last Notification:",
                            lastReceived,
                            Colors.white70,
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Last URL Detection:",
                            lastUrlDetection,
                            AppColors.primaryNeon,
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Last Scan:",
                            lastScanDisplay,
                            lastScanDisplay == "Success"
                                ? AppColors.safeGreen
                                : (lastScanDisplay == "Failed" ? AppColors.dangerRed : AppColors.textPrimary),
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Battery Optimization:",
                            isBatteryOptimizationIgnored ? "Unrestricted" : "Optimized (OEM)",
                            isBatteryOptimizationIgnored ? AppColors.safeGreen : AppColors.warningAmber,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Battery & OEM Guidance Card (Part 18)
                    if (!isBatteryOptimizationIgnored) ...[
                      CyberCard(
                        borderColor: AppColors.warningAmber,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: const [
                                Icon(Icons.battery_alert, color: AppColors.warningAmber, size: 20),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    "OEM Background Battery Restriction Detected",
                                    style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              "Realme, Oppo, Xiaomi, and Samsung devices may restrict background listeners when screen is off. To guarantee 24/7 background link scanning, exclude TitanShield from aggressive battery optimization.",
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppColors.warningAmber),
                                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                minimumSize: const Size(double.infinity, 38),
                              ),
                              icon: const Icon(Icons.power_settings_new, color: AppColors.warningAmber, size: 16),
                              label: const Text(
                                "CONFIGURE SYSTEM SETTINGS",
                                style: TextStyle(color: AppColors.warningAmber, fontWeight: FontWeight.bold, fontSize: 11),
                              ),
                              onPressed: () async {
                                await SmsProtectionService.requestIgnoreBatteryOptimizations();
                                Future.delayed(const Duration(seconds: 1), _refreshDiagnostics);
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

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
                          _buildDiagRow("Notification Package:", lastPackage, AppColors.textPrimary),
                          const SizedBox(height: 8),
                          _buildDiagRow(
                            "Contains URL:",
                            containsUrl ? "YES" : "NO",
                            containsUrl ? AppColors.safeGreen : AppColors.textMuted,
                          ),
                          const SizedBox(height: 8),
                          _buildDiagRow("Last Extracted URL:", lastExtractedUrl, AppColors.primaryNeon),
                          const SizedBox(height: 8),
                          _buildDiagRow("Raw Status:", rawScanStatus, Colors.white70),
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

                    // Action Buttons (Developer-only Run Protection Diagnostic)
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
