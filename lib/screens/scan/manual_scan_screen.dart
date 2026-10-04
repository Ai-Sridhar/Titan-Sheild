import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/colors.dart';
import '../../repositories/scan_repository.dart';
import '../../services/api_service.dart';
import '../../widgets/cyber_card.dart';
import '../../widgets/neon_button.dart';
import 'scan_result_screen.dart';

class ManualScanScreen extends StatefulWidget {
  const ManualScanScreen({super.key});

  @override
  State<ManualScanScreen> createState() => _ManualScanScreenState();
}

class _ManualScanScreenState extends State<ManualScanScreen> {
  final TextEditingController _urlController = TextEditingController();
  bool isScanning = false;
  String currentScanStep = "";
  String? errorMessage;


  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData('text/plain');
    if (data != null && data.text != null && data.text!.isNotEmpty) {
      setState(() {
        _urlController.text = data.text!.trim();
        errorMessage = null;
      });
    }
  }

  Future<void> _runScan() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      setState(() {
        errorMessage = "Please enter or paste a URL to scan";
      });
      return;
    }

    setState(() {
      isScanning = true;
      errorMessage = null;
      currentScanStep = "Normalizing and parsing URL...";
    });

    try {
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      setState(() {
        currentScanStep = "Extracting 30 canonical security features...";
      });

      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      setState(() {
        currentScanStep = "Running TitanShield Gradient Boosting Model...";
      });

      final scanResult = await ApiService.scanUrl(url, source: "manual");
      await ScanRepository.instance.recordScan(scanResult);

      if (!mounted) return;
      setState(() {
        isScanning = false;
      });

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ScanResultScreen(scan: scanResult),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isScanning = false;
        errorMessage = "Failed to complete scan: ${e.toString().replaceAll('Exception: ', '')}";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Scan URL"),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Card
              CyberCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withOpacity(0.12),
                      ),
                      child: const Icon(Icons.radar, color: AppColors.primary, size: 30),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "AI Phishing Scanner",
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            "Inspects lexical structure, domain age, security tokens, and phishing signatures.",
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Input Box
              const Text(
                "Enter URL or Link to Analyze",
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),

              TextField(
                controller: _urlController,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: InputDecoration(
                  hintText: "https://example.com/login",
                  prefixIcon: const Icon(Icons.link, color: AppColors.primary),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.content_paste, color: AppColors.primary),
                    onPressed: _pasteFromClipboard,
                    tooltip: "Paste from clipboard",
                  ),
                ),
                onSubmitted: (_) => _runScan(),
              ),

              const SizedBox(height: 14),

              if (errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerRed.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.dangerRed.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.dangerRed, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          errorMessage!,
                          style: const TextStyle(color: AppColors.dangerRed, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Scanning State Animation
              if (isScanning) ...[
                CyberCard(
                  borderColor: AppColors.primary,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const SizedBox(
                        height: 36,
                        width: 36,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        currentScanStep,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.primaryNeon,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        "TitanShield AI Detection Pipeline Active",
                        style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Scan Button
              NeonButton(
                text: "SCAN URL",
                icon: Icons.shield_outlined,
                isLoading: isScanning,
                onPressed: isScanning ? null : _runScan,
              ),

              const SizedBox(height: 28),

              // Threat Detection Guidelines
              CyberCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.info_outline, color: AppColors.primary, size: 20),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "TitanShield Phishing Interceptor",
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
                    const Text(
                      "• Real-time 30-feature lexical, structural, and entropy extraction.\n"
                      "• Sub-millisecond Gradient Boosting ML threat scoring.\n"
                      "• Instant risk level classification (Safe, Suspicious, Phishing).\n"
                      "• Explains detected threat markers (typosquatting, IP hosts, phishing lures).",
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

