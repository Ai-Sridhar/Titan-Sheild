import 'package:flutter/foundation.dart';

/// Dedicated URL Extraction & Normalization Service for TitanShield
/// Strictly conforms to Parts 8, 9, 10 & 34 of TitanShield specification.
class UrlExtractor {
  /// In-memory deduplication cache: normalizedUrl -> timestamp of last scan
  static final Map<String, DateTime> _dedupCache = {};

  /// 30-minute default deduplication window
  static const Duration defaultDedupWindow = Duration(minutes: 30);

  /// Extract all candidate URLs from raw text (e.g. incoming SMS body).
  /// Correctly extracts http://, https://, and www. links embedded in conversational text.
  /// Removes trailing punctuation without damaging valid URL paths or queries.
  static List<String> extractUrls(String text) {
    if (text.isEmpty) return const [];

    // Match http://, https://, or www. followed by valid domain & path characters
    final urlRegex = RegExp(
      r'(?:https?:\/\/|www\.)[^\s<>"]+',
      caseSensitive: false,
    );

    final matches = urlRegex.allMatches(text);
    final List<String> extracted = [];

    for (final match in matches) {
      String raw = match.group(0) ?? '';
      String cleaned = cleanTrailingPunctuation(raw);
      if (cleaned.isNotEmpty) {
        String normalized = normalizeUrl(cleaned);
        if (normalized.isNotEmpty && !extracted.contains(normalized)) {
          extracted.add(normalized);
        }
      }
    }

    return extracted;
  }

  /// Remove trailing punctuation: . , ! ? ) ] } ' " ; :
  /// Preserves valid balanced parentheses or path queries where appropriate.
  static String cleanTrailingPunctuation(String url) {
    String cleaned = url.trim();

    // Characters that are commonly punctuation at the end of sentences in SMS
    final trailingChars = {'.', ',', '!', '?', ')', ']', '}', '\'', '"', ';', ':'};

    while (cleaned.isNotEmpty && trailingChars.contains(cleaned[cleaned.length - 1])) {
      // If it's a closing parenthesis or bracket, only strip if there is no matching opening bracket in the URL
      final last = cleaned[cleaned.length - 1];
      if (last == ')') {
        final openCount = '('.allMatches(cleaned).length;
        final closeCount = ')'.allMatches(cleaned).length;
        if (closeCount > openCount) {
          cleaned = cleaned.substring(0, cleaned.length - 1);
          continue;
        } else {
          break;
        }
      }
      if (last == ']') {
        final openCount = '['.allMatches(cleaned).length;
        final closeCount = ']'.allMatches(cleaned).length;
        if (closeCount > openCount) {
          cleaned = cleaned.substring(0, cleaned.length - 1);
          continue;
        } else {
          break;
        }
      }
      cleaned = cleaned.substring(0, cleaned.length - 1);
    }

    return cleaned;
  }

  /// Normalize URL before scanning:
  /// - www.example.com -> https://www.example.com
  /// - Strips accidental trailing dots (e.g. https://example.com.)
  /// - Preserves valid paths, query parameters, and ports.
  static String normalizeUrl(String rawUrl) {
    String url = cleanTrailingPunctuation(rawUrl.trim());
    if (url.isEmpty) return '';

    // If starts with www., prepend https://
    if (url.toLowerCase().startsWith('www.')) {
      url = 'https://$url';
    }

    // If scheme is missing and looks like domain, ensure https://
    if (!url.toLowerCase().startsWith('http://') && !url.toLowerCase().startsWith('https://')) {
      url = 'https://$url';
    }

    // Try URI normalization
    try {
      final uri = Uri.parse(url);
      // Remove trailing dot from host if present (e.g. example.com.)
      String host = uri.host;
      if (host.endsWith('.')) {
        host = host.substring(0, host.length - 1);
      }

      // Rebuild normalized URI string
      return uri.replace(host: host).toString();
    } catch (_) {
      // If Uri.parse fails, return cleaned URL
      return url;
    }
  }

  /// Check if the URL was already processed within the deduplication window (default 30 mins)
  static bool isDuplicate(
    String url, {
    String? sender,
    Duration window = defaultDedupWindow,
  }) {
    final normalized = normalizeUrl(url);
    final key = sender != null && sender.isNotEmpty ? '$sender::$normalized' : normalized;
    final lastSeen = _dedupCache[key] ?? _dedupCache[normalized];

    if (lastSeen == null) return false;

    final diff = DateTime.now().difference(lastSeen);
    if (diff < window) {
      debugPrint('[UrlExtractor] Duplicate detected: $key (scanned ${diff.inSeconds}s ago, window: ${window.inMinutes}m)');
      return true;
    }

    return false;
  }

  /// Mark the URL as scanned in the deduplication cache
  static void markScanned(String url, {String? sender}) {
    final normalized = normalizeUrl(url);
    final now = DateTime.now();
    _dedupCache[normalized] = now;
    if (sender != null && sender.isNotEmpty) {
      _dedupCache['$sender::$normalized'] = now;
    }

    // Clean up entries older than 2 hours to avoid memory growth
    _dedupCache.removeWhere((_, time) => now.difference(time) > const Duration(hours: 2));
  }

  /// Clear the deduplication cache (useful for testing or manual resets)
  static void clearCache() {
    _dedupCache.clear();
  }
}