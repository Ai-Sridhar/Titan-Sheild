import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/colors.dart';
import '../../models/complaint_model.dart';
import '../../models/scan_model.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/neon_button.dart';
import '../fir/ai_fir_draft_screen.dart';

class ReportComplaintScreen extends StatefulWidget {
  final String? initialUrl;
  final String? evidenceId;
  final ScanModel? initialScan;

  const ReportComplaintScreen({
    super.key,
    this.initialUrl,
    this.evidenceId,
    this.initialScan,
  });

  @override
  State<ReportComplaintScreen> createState() => _ReportComplaintScreenState();
}

class _ReportComplaintScreenState extends State<ReportComplaintScreen> {
  final _formKey = GlobalKey<FormState>();

  String selectedCategory = AppConstants.cybercrimeCategories.first;
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final urlController = TextEditingController();
  final descriptionController = TextEditingController();
  final lossController = TextEditingController(text: "0.0");

  bool isSubmitting = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.initialUrl != null) {
      urlController.text = widget.initialUrl!;
    }
    _populateUserInfo();
  }

  void _populateUserInfo() async {
    final profile = await AuthService.getCurrentUserProfile();
    if (mounted) {
      setState(() {
        if (nameController.text.isEmpty && profile != null) {
          nameController.text = profile.fullName;
        }
        if (emailController.text.isEmpty && profile != null) {
          emailController.text = profile.email;
        }
        if (phoneController.text.isEmpty && profile?.phone != null) {
          phoneController.text = profile!.phone!;
        }
      });
    }
  }

  Future<void> _submitComplaint() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isSubmitting = true;
      errorMessage = null;
    });

    try {
      final loss = double.tryParse(lossController.text.trim()) ?? 0.0;
      final evidenceIds = widget.evidenceId != null ? [widget.evidenceId!] : <String>[];

      final complaint = ComplaintModel(
        id: '',
        category: selectedCategory,
        complainantName: nameController.text.trim(),
        complainantEmail: emailController.text.trim(),
        complainantPhone: phoneController.text.trim(),
        incidentDate: DateTime.now().toIso8601String(),
        suspectUrl: urlController.text.trim(),
        description: descriptionController.text.trim(),
        financialLoss: loss,
        evidenceIds: evidenceIds,
        status: "Draft",
        createdAt: DateTime.now().toIso8601String(),
        updatedAt: DateTime.now().toIso8601String(),
      );

      final created = await ApiService.createComplaint(complaint);
      if (!mounted) return;

      setState(() {
        isSubmitting = false;
      });

      // Show Success Dialog with direct action to generate AI FIR Draft
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.cardBgElevated,
          title: Row(
            children: const [
              Icon(Icons.check_circle, color: AppColors.safeGreen, size: 26),
              SizedBox(width: 10),
              Expanded(
                child: Text("Complaint Registered", style: TextStyle(color: Colors.white, fontSize: 18)),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Complaint #${created.id.substring(0, 8)} successfully registered and logged in TitanShield Case Manager.",
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 14),
              const Text(
                "Would you like to automatically generate an AI-Assisted FIR Draft ready for police/portal submission?",
                style: TextStyle(color: AppColors.primaryNeon, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              child: const Text("View Later"),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.auto_awesome, size: 18),
              label: const Text("Generate AI FIR Draft"),
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AiFirDraftScreen(
                      complaintId: created.id,
                      scan: widget.initialScan,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isSubmitting = false;
        errorMessage = "Submission error: ${e.toString().replaceAll('Exception: ', '')}";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Report Cybercrime"),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Info Banner
                CyberCard(
                  borderColor: AppColors.primary.withOpacity(0.4),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.shield_outlined, color: AppColors.primary, size: 28),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          "Structured for National Cybercrime Portal (cybercrime.gov.in) & IT Act compliance.",
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.dangerRed.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.dangerRed.withOpacity(0.4)),
                    ),
                    child: Text(errorMessage!, style: const TextStyle(color: AppColors.dangerRed, fontSize: 13)),
                  ),
                ],

                // Category Selection
                const Text("Incident Category", style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  dropdownColor: AppColors.cardBgElevated,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.category, color: AppColors.primary)),
                  items: AppConstants.cybercrimeCategories.map((c) {
                    return DropdownMenuItem(value: c, child: Text(c));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => selectedCategory = val);
                  },
                ),
                const SizedBox(height: 16),

                // Suspect URL
                const Text("Suspect URL / Fraudulent Link", style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: urlController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "https://suspicious-link.com",
                    prefixIcon: Icon(Icons.link, color: AppColors.primary),
                  ),
                  validator: (v) => (v == null || v.isEmpty) ? "Please provide the suspect URL" : null,
                ),
                const SizedBox(height: 16),

                // Complainant Name & Contact
                const Text("Complainant Information", style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(labelText: "Full Name", prefixIcon: Icon(Icons.person, color: AppColors.primary)),
                  validator: (v) => (v == null || v.isEmpty) ? "Enter your name" : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: emailController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(labelText: "Email", prefixIcon: Icon(Icons.email, color: AppColors.primary)),
                        validator: (v) => (v == null || v.isEmpty) ? "Enter email" : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: phoneController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(labelText: "Phone", prefixIcon: Icon(Icons.phone, color: AppColors.primary)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Financial Loss
                const Text("Financial Loss Incurred (INR)", style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: lossController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "0.00",
                    prefixIcon: Icon(Icons.currency_rupee, color: AppColors.warningAmber),
                  ),
                ),
                const SizedBox(height: 16),

                // Incident Statement
                const Text("Incident Factual Statement", style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: descriptionController,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Describe how you encountered the link, any messages received, and any actions taken...",
                  ),
                  validator: (v) => (v == null || v.isEmpty) ? "Please provide a brief statement" : null,
                ),
                const SizedBox(height: 28),

                NeonButton(
                  text: "SUBMIT COMPLAINT",
                  icon: Icons.send_rounded,
                  isLoading: isSubmitting,
                  onPressed: _submitComplaint,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
