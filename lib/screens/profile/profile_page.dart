import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/colors.dart';
import '../../models/user_profile.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../services/sms_protection_service.dart';
import '../../services/user_service.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/neon_button.dart';
import '../auth/login_screen.dart';
import 'security_diagnostics_screen.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  UserProfile? _profile;
  String currentServerUrl = "";
  bool isLoading = true;
  bool isSmsProtectionEnabled = true;
  bool isNotificationAccessGranted = false;
  bool isListenerConnected = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => isLoading = true);
    final prof = await AuthService.getCurrentUserProfile();
    final url = await ApiService.getBaseUrl();
    final smsEnabled = await SmsProtectionService.isEnabled();
    final accessGranted = await SmsProtectionService.isNotificationAccessGranted();
    final listenerConnected = await SmsProtectionService.isNotificationListenerConnected();

    if (mounted) {
      setState(() {
        _profile = prof;
        currentServerUrl = url;
        isSmsProtectionEnabled = smsEnabled;
        isNotificationAccessGranted = accessGranted;
        isListenerConnected = listenerConnected;
        isLoading = false;
      });
    }
  }

  void _showEditProfileDialog() {
    if (_profile == null) return;
    final nameCtrl = TextEditingController(text: _profile!.fullName);
    final phoneCtrl = TextEditingController(text: _profile!.phone ?? "");
    final cityCtrl = TextEditingController(text: _profile!.city ?? "");
    final stateCtrl = TextEditingController(text: _profile!.state ?? "");

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBgElevated,
        title: const Text("Edit Profile Details", style: TextStyle(color: Colors.white, fontSize: 18)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "Full Name"),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "Phone Number"),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: cityCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(labelText: "City"),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: stateCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(labelText: "State"),
                    ),
                  ),
                ],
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
                final nav = Navigator.of(ctx);
                final updated = _profile!.copyWith(
                  fullName: nameCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  city: cityCtrl.text.trim(),
                  state: stateCtrl.text.trim(),
                );
                await UserService.saveProfile(updated);
                if (mounted) {
                  nav.pop();
                  _loadProfile();
                }
              },
              child: const Text("Save"),
            ),
          ],
        ),
      );
    }

    void _showServerConfigDialog() {
      final urlController = TextEditingController(text: currentServerUrl);

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.cardBgElevated,
          title: const Text("Configure TitanShield Server", style: TextStyle(color: Colors.white, fontSize: 18)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Set the backend FastAPI server URL:",
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: urlController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: "Base URL",
                  hintText: AppConstants.productionBaseUrl,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text("Reset to Production HF Space", style: TextStyle(fontSize: 11)),
                    onPressed: () => urlController.text = AppConstants.productionBaseUrl,
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                final nav = Navigator.of(ctx);
                final scaffold = ScaffoldMessenger.of(context);
                if (urlController.text.trim().isNotEmpty) {
                  await ApiService.setBaseUrl(urlController.text.trim());
                  if (mounted) {
                    nav.pop();
                    _loadProfile();
                    scaffold.showSnackBar(
                      const SnackBar(content: Text("Server URL updated successfully.")),
                    );
                  }
                }
              },
              child: const Text("Save"),
            ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBgElevated,
        title: Row(
          children: const [
            Icon(Icons.shield, color: AppColors.primary, size: 26),
            SizedBox(width: 10),
            Text(AppConstants.appName, style: TextStyle(color: Colors.white, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              "\"An AI Integrated System for Real-Time Phishing Detection, Digital Safety, and Smart Cybercrime Reporting\"",
              style: TextStyle(color: AppColors.primaryNeon, fontSize: 12, fontStyle: FontStyle.italic),
            ),
            SizedBox(height: 14),
            Text(
              "• Detection Engine: 30-Feature Gradient Boosting Model\n"
              "• Accuracy: 97.4% on Benchmark\n"
              "• Modules: Notification Guard, Evidence Vault, AI FIR Drafting, Case Tracker\n"
              "• Version: 1.0.0",
              style: TextStyle(color: AppColors.textPrimary, fontSize: 13, height: 1.5),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }

  void _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBgElevated,
        title: const Text("Confirm Logout", style: TextStyle(color: Colors.white)),
        content: const Text("Are you sure you want to sign out of TitanShield?", style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.dangerRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Logout"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await AuthService.logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final name = _profile?.fullName ?? "Protected User";
    final email = _profile?.email ?? AuthService.currentUser?.email ?? "";
    final phone = _profile?.phone ?? "Not provided";
    final location = [_profile?.city, _profile?.state, _profile?.country]
        .where((s) => s != null && s.isNotEmpty)
        .join(", ");

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Profile & Settings"),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: _showEditProfileDialog,
            tooltip: "Edit Profile",
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // User Profile Header Card
              CyberCard(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withValues(alpha: 0.15),
                        border: Border.all(color: AppColors.primary, width: 1.5),
                      ),
                      child: const Icon(Icons.person, size: 36, color: AppColors.primary),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            email,
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.safeGreen.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              "AUTHENTICATED USER",
                              style: TextStyle(
                                color: AppColors.safeGreen,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Contact & Details
              CyberCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Account Details", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    const Divider(color: AppColors.border, height: 16),
                    _buildInfoRow("Phone", phone.isNotEmpty ? phone : "Not configured"),
                    const SizedBox(height: 8),
                    _buildInfoRow("Location", location.isNotEmpty ? location : "India"),
                    const SizedBox(height: 8),
                    _buildInfoRow("Alert Sensitivity", _profile?.alertLevel == 'critical_only' ? "Critical Only" : "All Detections"),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                "Protection Settings",
                style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),

              CyberCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Messaging Link Protection Switch
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        "Messaging Link Protection",
                        style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text(
                        "Analyze links received through your default messaging app.",
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                      value: isSmsProtectionEnabled,
                      activeTrackColor: AppColors.primary,
                      onChanged: (val) async {
                        await SmsProtectionService.setEnabled(val);
                        setState(() => isSmsProtectionEnabled = val);
                      },
                    ),

                    const Divider(color: AppColors.border, height: 20),

                    // Protection Status Indicator
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Protection Status:",
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: (isSmsProtectionEnabled ? AppColors.safeGreen : AppColors.warningAmber).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isSmsProtectionEnabled ? AppColors.safeGreen : AppColors.warningAmber,
                            ),
                          ),
                          child: Text(
                            isSmsProtectionEnabled ? "Enabled" : "Disabled",
                            style: TextStyle(
                              color: isSmsProtectionEnabled ? AppColors.safeGreen : AppColors.warningAmber,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Notification Listener Lifecycle Status (Part 11)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Notification Listener:",
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: (isListenerConnected ? AppColors.safeGreen : AppColors.dangerRed).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isListenerConnected ? AppColors.safeGreen : AppColors.dangerRed,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isListenerConnected ? Icons.check_circle : Icons.error_outline,
                                size: 12,
                                color: isListenerConnected ? AppColors.safeGreen : AppColors.dangerRed,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isListenerConnected ? "Connected" : "Disconnected",
                                style: TextStyle(
                                  color: isListenerConnected ? AppColors.safeGreen : AppColors.dangerRed,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Notification Access Status (Part 12)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Notification Access:",
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: (isNotificationAccessGranted ? AppColors.safeGreen : AppColors.warningAmber).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isNotificationAccessGranted ? AppColors.safeGreen : AppColors.warningAmber,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isNotificationAccessGranted ? Icons.check_circle : Icons.warning_amber_rounded,
                                size: 12,
                                color: isNotificationAccessGranted ? AppColors.safeGreen : AppColors.warningAmber,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isNotificationAccessGranted ? "Connected" : "Not Connected",
                                style: TextStyle(
                                  color: isNotificationAccessGranted ? AppColors.safeGreen : AppColors.warningAmber,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Action Button: Open Notification Access (Part 13)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: isNotificationAccessGranted ? AppColors.primary : AppColors.warningAmber,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: Icon(
                          Icons.settings,
                          size: 16,
                          color: isNotificationAccessGranted ? AppColors.primary : AppColors.warningAmber,
                        ),
                        label: Text(
                          isNotificationAccessGranted
                              ? "Open Notification Access Settings"
                              : "Enable Notification Access",
                          style: TextStyle(
                            fontSize: 12,
                            color: isNotificationAccessGranted ? AppColors.primary : AppColors.warningAmber,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: () async {
                          await SmsProtectionService.openNotificationAccessSettings();
                          // Refresh state when coming back
                          Future.delayed(const Duration(seconds: 1), _loadProfile);
                        },
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      "• Protection currently covers message notifications from your device's default messaging application. Other messaging/social apps are not monitored.",
                      style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic),
                    ),

                    const Divider(color: AppColors.border, height: 24),

                    // Security Diagnostics Navigation Tile (Part 28)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.developer_mode, color: AppColors.primary),
                      title: const Text(
                        "Security Diagnostics",
                        style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        "Real physical-device telemetry & 6-point verification",
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, color: AppColors.textMuted, size: 14),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SecurityDiagnosticsScreen()),
                        ).then((_) => _loadProfile());
                      },
                    ),

                    const Divider(color: AppColors.border, height: 24),

                    // Backend Server Endpoint
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.dns, color: AppColors.primary),
                      title: const Text(
                        "Backend Server Endpoint",
                        style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        currentServerUrl.isNotEmpty ? currentServerUrl : "Configuring...",
                        style: const TextStyle(color: AppColors.primaryNeon, fontSize: 12),
                      ),
                      trailing: const Icon(Icons.edit, color: AppColors.primary, size: 18),
                      onTap: _showServerConfigDialog,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                "Information & System",
                style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),

              CyberCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.info_outline, color: AppColors.primary),
                      title: const Text(
                        "About TitanShield",
                        style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        "System specifications and AI model metrics",
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, color: AppColors.textMuted, size: 14),
                      onTap: _showAboutDialog,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              NeonButton(
                text: "SIGN OUT",
                icon: Icons.logout,
                isOutlined: true,
                color: AppColors.dangerRed,
                onPressed: _handleLogout,
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 13),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}