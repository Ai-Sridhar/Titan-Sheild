import 'dart:io';
import 'package:flutter/material.dart';
import '../core/constants/colors.dart';
import '../models/scan_model.dart';
import '../models/fir_model.dart';
import '../services/biometric_auth_service.dart';
import '../services/pdf_report_service.dart';

/// Manages secure document export UX progression and phone biometric authentication.
/// Distinguishes between Download PDF (save to device + open/share options) and Share PDF (direct share sheet).
/// Strictly fulfills Parts 9, 10, 11, 12, 13, 34, 35.
class SecureDocumentExporter {
  static bool _isExporting = false;

  static bool get isExporting => _isExporting;

  /// Securely download and save PDF report to local device storage after device authentication
  static Future<void> downloadPdf({
    required BuildContext context,
    required ScanModel scan,
    FirDraftModel? firDraft,
  }) async {
    if (_isExporting) return;

    // 1. Authorize via phone's genuine Biometric / Device Credential (Part 10)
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
    final ValueNotifier<String> statusNotifier = ValueNotifier<String>("Preparing Secure Document...");

    if (!context.mounted) {
      _isExporting = false;
      return;
    }

    _showProgressDialog(context, statusNotifier);

    try {
      await Future.delayed(const Duration(milliseconds: 250));
      statusNotifier.value = "Generating forensic report...";

      final bytes = await PdfReportService.generatePdfBytes(
        scan: scan,
        firDraft: firDraft,
      );

      statusNotifier.value = "Securing document...";
      await Future.delayed(const Duration(milliseconds: 150));

      final File file = await PdfReportService.savePdfFile(
        bytes: bytes,
        scan: scan,
      );

      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // dismiss progress dialog
        _showDownloadSuccessDialog(context, file, scan.url);
      }
    } catch (e) {
      debugPrint('[SecureDocumentExporter] Download failed: $e');
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Unable to download the report. Please try again."),
            backgroundColor: AppColors.dangerRed,
          ),
        );
      }
    } finally {
      _isExporting = false;
    }
  }

  /// Securely generate and share PDF report via Android share sheet after device authentication
  static Future<void> sharePdf({
    required BuildContext context,
    required ScanModel scan,
    FirDraftModel? firDraft,
  }) async {
    if (_isExporting) return;

    // 1. Authorize via phone's genuine Biometric / Device Credential (Part 11)
    final bool authorized = await BiometricAuthService.requestExportAuthorization(context);
    if (!authorized) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Authentication required to share protected digital evidence."),
            backgroundColor: AppColors.dangerRed,
          ),
        );
      }
      return;
    }

    _isExporting = true;
    final ValueNotifier<String> statusNotifier = ValueNotifier<String>("Preparing Secure Document...");

    if (!context.mounted) {
      _isExporting = false;
      return;
    }

    _showProgressDialog(context, statusNotifier);

    try {
      await Future.delayed(const Duration(milliseconds: 250));
      statusNotifier.value = "Generating forensic report...";

      final bytes = await PdfReportService.generatePdfBytes(
        scan: scan,
        firDraft: firDraft,
      );

      statusNotifier.value = "Securing document...";
      await Future.delayed(const Duration(milliseconds: 150));

      final File file = await PdfReportService.savePdfFile(
        bytes: bytes,
        scan: scan,
      );

      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // dismiss progress dialog
        // Part 35: Directly open system share sheet
        await PdfReportService.shareDocument(file, url: scan.url);
      }
    } catch (e) {
      debugPrint('[SecureDocumentExporter] Share failed: $e');
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Unable to share the report. Please try again."),
            backgroundColor: AppColors.dangerRed,
          ),
        );
      }
    } finally {
      _isExporting = false;
    }
  }

  /// Backward-compatible alias for downloadPdf
  static Future<void> exportReport({
    required BuildContext context,
    required ScanModel scan,
    FirDraftModel? firDraft,
  }) => downloadPdf(context: context, scan: scan, firDraft: firDraft);

  static void _showProgressDialog(BuildContext context, ValueNotifier<String> statusNotifier) {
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
  }

  /// Download success UI (Part 34)
  static void _showDownloadSuccessDialog(BuildContext context, File file, String targetUrl) {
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
                "PDF Downloaded Successfully",
                style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Protected Cybersecurity Incident & Forensic Report saved to device storage.",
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
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.share, size: 16),
            label: const Text("Share PDF"),
            onPressed: () {
              Navigator.pop(ctx);
              PdfReportService.shareDocument(file, url: targetUrl);
            },
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.safeGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text("Open PDF", style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () {
              Navigator.pop(ctx);
              PdfReportService.openDocument(file);
            },
          ),
        ],
      ),
    );
  }
}
