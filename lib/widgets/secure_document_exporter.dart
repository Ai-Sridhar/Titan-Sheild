import 'dart:io';
import 'package:flutter/material.dart';
import '../core/constants/colors.dart';
import '../models/scan_model.dart';
import '../models/fir_model.dart';
import '../services/biometric_auth_service.dart';
import '../services/pdf_report_service.dart';

/// Manages secure document export UX progression and phone biometric authentication.
/// Strictly fulfills Parts 10, 11, 13, 14, 15.
class SecureDocumentExporter {
  static bool _isExporting = false;

  static bool get isExporting => _isExporting;

  /// Execute the secure document export flow
  static Future<void> exportReport({
    required BuildContext context,
    required ScanModel scan,
    FirDraftModel? firDraft,
  }) async {
    if (_isExporting) return; // Prevent duplicate taps (Part 14)

    // 1. Authorize via phone's genuine Biometric / Device Credential (Part 11)
    final bool authorized = await BiometricAuthService.requestExportAuthorization(context);
    if (!authorized) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Authentication required to export protected digital evidence."),
            backgroundColor: AppColors.dangerRed,
          ),
        );
      }
      return;
    }

    _isExporting = true;

    // 2. Show UX progression dialog (Part 14)
    final ValueNotifier<String> statusNotifier = ValueNotifier<String>("Preparing Secure Document...");

    if (!context.mounted) {
      _isExporting = false;
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: AppColors.cardBgElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
          content: ValueListenableBuilder<String>(
            valueListenable: statusNotifier,
            builder: (ctx, status, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2.5),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Text(
                      status,
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    try {
      // Phase 1: Preparing
      await Future.delayed(const Duration(milliseconds: 300));
      statusNotifier.value = "Generating forensic report...";

      // Phase 2: Generate PDF bytes with 9 sections & SHA-256 hash
      final bytes = await PdfReportService.generatePdfBytes(
        scan: scan,
        firDraft: firDraft,
      );

      // Phase 3: Securing & Saving document
      statusNotifier.value = "Securing document...";
      await Future.delayed(const Duration(milliseconds: 200));

      final File file = await PdfReportService.savePdfFile(
        bytes: bytes,
        scan: scan,
      );

      // Dismiss progression dialog
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      // Phase 4: Success UI with Open/Share options (Part 13)
      if (context.mounted) {
        _showSuccessDialog(context, file, scan.url);
      }
    } catch (e) {
      debugPrint('[SecureDocumentExporter] Export failed: $e');
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Unable to generate the report. Please try again."),
            backgroundColor: AppColors.dangerRed,
          ),
        );
      }
    } finally {
      _isExporting = false;
    }
  }

  static void _showSuccessDialog(BuildContext context, File file, String targetUrl) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBgElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.safeGreen, width: 1.5),
        ),
        title: Row(
          children: const [
            Icon(Icons.verified_user_rounded, color: AppColors.safeGreen, size: 26),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                "Document Exported",
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Protected Cybersecurity Incident & Forensic Report generated successfully.",
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.picture_as_pdf, color: AppColors.primaryNeon, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      file.uri.pathSegments.last,
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontFamily: 'monospace'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Close", style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.share, size: 18),
            label: const Text("Share / Open", style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () {
              Navigator.pop(ctx);
              PdfReportService.shareOrOpenDocument(file, url: targetUrl);
            },
          ),
        ],
      ),
    );
  }
}
