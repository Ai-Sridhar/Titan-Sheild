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

    if (mounted) {
      setState(() {
        _profile = prof;
        currentServerUrl = url;
        isSmsProtectionEnabled = smsEnabled;
        isNotificationAccessGranted = accessGranted;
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
              final updated = _profile!.copyWith(
                fullName: nameCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
                city: cityCtrl.text.trim(),
                state: stateCtrl.text.trim(),
              );
              await UserService.saveProfile(updated);
              if (mounted) {
                Navigator.pop(ctx);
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
              if (urlController.text.trim().isNotEmpty) {
                await ApiService.setBaseUrl(urlController.text.trim());
                if (mounted) {
                  Navigator.pop(ctx);
                  _loadProfile();
                  ScaffoldMessenger.of(context).showSnackBar(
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
                    // SMS Link Protection Switch
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        "SMS Link Protection",
                        style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text(
                        "TitanShield checks incoming SMS notifications for links and analyzes detected links for phishing and other threats.",
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                      value: isSmsProtectionEnabled,
                      activeColor: AppColors.primary,
                      onChanged: (val) async {
                        await SmsProtectionService.setEnabled(val);
                        setState(() => isSmsProtectionEnabled = val);
                      },
                    ),

                    const Divider(color: AppColors.border, height: 20),

                    // Notification Access Status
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
                                isNotificationAccessGranted ? "Granted" : "Not Granted",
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

                    const SizedBox(height: 12),

                    // Action Buttons: Open Notification Access & Test SMS
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.primary),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: const Icon(Icons.settings, size: 16, color: AppColors.primary),
                            label: const Text("Access Settings", style: TextStyle(fontSize: 11, color: AppColors.primary)),
                            onPressed: () async {
                              await SmsProtectionService.openNotificationAccessSettings();
                              // Refresh state when coming back
                              Future.delayed(const Duration(seconds: 1), _loadProfile);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                              foregroundColor: AppColors.primary,
                              elevation: 0,
                              side: const BorderSide(color: AppColors.primary),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: const Icon(Icons.science, size: 16, color: AppColors.primary),
                            label: const Text("Test SMS", style: TextStyle(fontSize: 11, color: AppColors.primary)),
                            onPressed: () async {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Simulating incoming SMS with suspicious test link..."),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                              await SmsProtectionService.simulateSmsNotification(
                                sender: "HDFC-BANK",
                                message: "URGENT: Your account is locked. Verify immediately at https://secure-bank-login.xyz/portal to avoid suspension.",
                              );
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      "• SMS ONLY. WhatsApp, Telegram, and other messaging apps are strictly ignored.",
                      style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic),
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
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 13)),
      ],
    );
  }
}