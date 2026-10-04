import 'package:flutter/foundation.dart';
import 'sms_protection_service.dart';
import 'url_extractor.dart';

/// Legacy bridge for SMS Service delegating to SmsProtectionService
class SmsService {
  /// Start the SMS notification link listener
  static void startListener() {
    try {
      SmsProtectionService.init();
      debugPrint('[TitanShield SMS] SMS Protection listener initiated.');
    } catch (e) {
      debugPrint('[TitanShield SMS] Error starting SMS Protection listener: $e');
    }
  }

  /// URL extraction delegating to UrlExtractor
  static String? extractUrl(String text) {
    final urls = UrlExtractor.extractUrls(text);
    return urls.isNotEmpty ? urls.first : null;
  }
}
