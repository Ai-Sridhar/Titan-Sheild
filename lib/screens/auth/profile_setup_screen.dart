import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/neon_button.dart';
import '../navigation/main_navigation.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool _isSaving = false;

  // Form Fields
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _countryController = TextEditingController(text: "India");

  // Protection Preferences
  bool _notificationMonitoring = true;
  bool _threatAlerts = true;
  bool _evidenceAutoSave = true;
  String _alertLevel = "all";
  final String _preferredLanguage = "English";

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  void _loadInitialData() async {
    final user = AuthService.currentUser;
    if (user != null) {
      final existing = await UserService.getProfile(user.uid);
      if (mounted) {
        setState(() {
          _nameController.text = existing?.fullName ?? user.displayName ?? "";
          _phoneController.text = existing?.phone ?? "";
          _cityController.text = existing?.city ?? "";
          _stateController.text = existing?.state ?? "";
          _countryController.text = existing?.country ?? "India";
        });
      }
    }
  }

  Future<void> _completeSetup() async {
    final user = AuthService.currentUser;
    if (user == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final updatedProfile = UserProfile(
        uid: user.uid,
        fullName: _nameController.text.trim().isNotEmpty
            ? _nameController.text.trim()
            : (user.displayName ?? "Security Analyst"),
        email: user.email ?? "",
        phone: _phoneController.text.trim(),
        city: _cityController.text.trim(),
        state: _stateController.text.trim(),
        country: _countryController.text.trim(),
        preferredLanguage: _preferredLanguage,
        themeMode: "dark",
        notificationMonitoring: _notificationMonitoring,
        threatAlerts: _threatAlerts,
        evidenceAutoSave: _evidenceAutoSave,
        alertLevel: _alertLevel,
        profileCompleted: true,
        createdAt: DateTime.now().toIso8601String(),
        updatedAt: DateTime.now().toIso8601String(),
      );

      await UserService.saveProfile(updatedProfile);

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigation()),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error saving profile: $e")),
      );
    }
  }

  void _nextStep() {
    if (_currentStep < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _completeSetup();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Initial Protection Setup"),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress Bar (4 Steps)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                children: List.generate(4, (index) {
                  final isActive = index <= _currentStep;
                  return Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 4,
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.primary : AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),

            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (idx) => setState(() => _currentStep = idx),
                children: [
                  _buildStep1Welcome(),
                  _buildStep2PersonalInfo(),
                  _buildStep3SecurityConfig(),
                  _buildStep4Ready(),
                ],
              ),
            ),

            // Bottom Action Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  if (_currentStep > 0 && _currentStep < 3) ...[
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      ),
                      onPressed: () {
                        _pageController.previousPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: const Text("Back"),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: NeonButton(
                      text: _currentStep == 3 ? "CONTINUE TO TITANSHIELD" : "CONTINUE",
                      isLoading: _isSaving,
                      onPressed: _nextStep,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1Welcome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.12),
              border: Border.all(color: AppColors.primary, width: 2),
            ),
            child: const Icon(Icons.shield_outlined, size: 70, color: AppColors.primary),
          ),
          const SizedBox(height: 32),
          const Text(
            "Welcome to TitanShield",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            "Your intelligent defense against phishing attacks, fraudulent links, and digital cybercrime.",
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 28),
          CyberCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: const [
                _FeatureRow(icon: Icons.radar, title: "Real-Time AI Scan", desc: "30-Feature Gradient Boosting detection"),
                SizedBox(height: 12),
                _FeatureRow(icon: Icons.notifications_active, title: "Proactive Guard", desc: "Intercepts malicious links early"),
                SizedBox(height: 12),
                _FeatureRow(icon: Icons.gavel, title: "Smart Reporting", desc: "Digital evidence vault & AI FIR drafts"),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2PersonalInfo() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Tell Us About You",
            style: TextStyle(color: AppColors.textPrimary, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            "Basic details used to populate your security profile and complaint statements.",
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 24),

          TextField(
            controller: _nameController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: "Full Name *",
              prefixIcon: Icon(Icons.person, color: AppColors.primary),
            ),
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: "Phone Number (Optional)",
              prefixIcon: Icon(Icons.phone, color: AppColors.primary),
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cityController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: "City"),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _stateController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: "State"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep3SecurityConfig() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Configure Protection",
            style: TextStyle(color: AppColors.textPrimary, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            "Customize active defense modules and notification triggers.",
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 20),

          CyberCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("Notification Monitoring", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text("Scan URLs in incoming messages", style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  value: _notificationMonitoring,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => _notificationMonitoring = v),
                ),
                const Divider(color: AppColors.border),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("Real-Time Threat Alerts", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text("High priority warning banners", style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  value: _threatAlerts,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => _threatAlerts = v),
                ),
                const Divider(color: AppColors.border),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("Evidence Auto-Save", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text("Preserve high-risk threat scans", style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  value: _evidenceAutoSave,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => _evidenceAutoSave = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          const Text("Alert Sensitivity Level", style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _alertLevel,
            dropdownColor: AppColors.cardBgElevated,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            items: const [
              DropdownMenuItem(value: "all", child: Text("All Detections (Recommended)")),
              DropdownMenuItem(value: "high_critical", child: Text("High & Critical Threats Only")),
              DropdownMenuItem(value: "critical_only", child: Text("Critical Threats Only")),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _alertLevel = v);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStep4Ready() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.safeGreen.withValues(alpha: 0.12),
              border: Border.all(color: AppColors.safeGreen, width: 2),
            ),
            child: const Icon(Icons.verified, size: 70, color: AppColors.safeGreen),
          ),
          const SizedBox(height: 28),
          const Text(
            "You're Ready!",
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            "Your TitanShield cybersecurity protection workstation is fully configured.",
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 28),
          CyberCard(
            padding: const EdgeInsets.all(16),
            borderColor: AppColors.safeGreen.withValues(alpha: 0.4),
            child: Row(
              children: const [
                Icon(Icons.lock_outline, color: AppColors.safeGreen, size: 24),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "All communications, evidence records, and scans are isolated to your authenticated account.",
                    style: TextStyle(color: AppColors.textPrimary, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;

  const _FeatureRow({required this.icon, required this.title, required this.desc});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
              Text(desc, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
            ],
          ),
        ),
      ],
    );
  }
}
