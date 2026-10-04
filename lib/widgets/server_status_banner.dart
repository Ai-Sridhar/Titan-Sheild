import 'package:flutter/material.dart';
import '../core/constants/colors.dart';
import '../services/api_service.dart';

class ServerStatusBanner extends StatefulWidget {
  const ServerStatusBanner({super.key});

  @override
  State<ServerStatusBanner> createState() => _ServerStatusBannerState();
}

class _ServerStatusBannerState extends State<ServerStatusBanner> {
  bool isOnline = true;
  String modelVersion = "1.0.0";
  String serverUrl = "";

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  void _checkStatus() async {
    final health = await ApiService.checkHealth();
    final url = await ApiService.getBaseUrl();
    if (mounted) {
      setState(() {
        isOnline = health['status'] == 'ok';
        modelVersion = health['model_version'] ?? '1.0.0';
        serverUrl = url;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isOnline) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.safeGreen.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.safeGreen.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cloud_done, color: AppColors.safeGreen, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                "TitanShield AI Online (v$modelVersion) • $serverUrl",
                style: const TextStyle(
                  color: AppColors.safeGreen,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warningAmber.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.warningAmber.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, color: AppColors.warningAmber, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "TitanShield Server Offline",
                  style: TextStyle(
                    color: AppColors.warningAmber,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  "Targeting $serverUrl. Local fallback mode active.",
                  style: TextStyle(
                    color: AppColors.warningAmber.withOpacity(0.8),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.warningAmber, size: 18),
            onPressed: _checkStatus,
            tooltip: "Retry connection",
          ),
        ],
      ),
    );
  }
}
