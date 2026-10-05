import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/scan_model.dart';
import '../models/incident_model.dart';

class IncidentService {
  static const String scanKey = "titanshield_recent_scans";
  static const String legacyKey = "phishing_incidents";

  /// Normalize URL for reliable matching and deduplication across sources
  static String normalizeUrl(String url) {
    var u = url.trim().toLowerCase();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }

  /// Strictly merges existing and incoming scans, ensuring 30-feature data and richer metadata are never lost.
  /// Strictly fulfills Part 5:
  /// - existing (30) + incoming (0) => 30 features
  /// - existing (0) + incoming (30) => 30 features
  /// - richer metadata (sourceType, sender, messageExcerpt, indicators) always preserved.
  static ScanModel mergeScans(ScanModel existing, ScanModel incoming) {
    // 1. Preserve 30 features
    final Map<String, int> preservedFeatures =
        (incoming.featureDict.length >= existing.featureDict.length && incoming.featureDict.isNotEmpty)
            ? incoming.featureDict
            : (existing.featureDict.isNotEmpty ? existing.featureDict : incoming.featureDict);

    final int preservedFeaturesUsed = preservedFeatures.isNotEmpty
        ? preservedFeatures.length
        : (incoming.featuresUsed >= existing.featuresUsed ? incoming.featuresUsed : existing.featuresUsed);

    // 2. Preserve messaging/source metadata
    final isIncomingMsg = incoming.isMessaging;
    final isExistingMsg = existing.isMessaging;

    final String finalScanSource = isIncomingMsg
        ? incoming.scanSource
        : (isExistingMsg ? existing.scanSource : incoming.scanSource);

    final String finalSourceType = isIncomingMsg
        ? incoming.sourceType
        : (isExistingMsg ? existing.sourceType : incoming.sourceType);

    final String? finalSender = (incoming.sender != null && incoming.sender!.isNotEmpty)
        ? incoming.sender
        : existing.sender;

    final String? finalExcerpt = (incoming.messageExcerpt != null && incoming.messageExcerpt!.isNotEmpty)
        ? incoming.messageExcerpt
        : existing.messageExcerpt;

    final List<String> finalIndicators = incoming.indicators.isNotEmpty
        ? incoming.indicators
        : existing.indicators;

    final List<String> finalHighlights = incoming.highlights.isNotEmpty
        ? incoming.highlights
        : existing.highlights;

    return incoming.copyWith(
      id: incoming.id.isNotEmpty ? incoming.id : existing.id,
      url: incoming.url.isNotEmpty ? incoming.url : existing.url,
      normalizedUrl: incoming.normalizedUrl.isNotEmpty ? incoming.normalizedUrl : existing.normalizedUrl,
      domain: incoming.domain.isNotEmpty ? incoming.domain : existing.domain,
      prediction: (incoming.prediction != 'unknown' && incoming.prediction.isNotEmpty)
          ? incoming.prediction
          : existing.prediction,
      label: (incoming.label != 'Unknown' && incoming.label.isNotEmpty)
          ? incoming.label
          : existing.label,
      confidence: incoming.confidence > 0 ? incoming.confidence : existing.confidence,
      riskScore: incoming.riskScore > 0 ? incoming.riskScore : existing.riskScore,
      riskLevel: (incoming.riskLevel != 'Low' || existing.riskLevel == 'Low')
          ? incoming.riskLevel
          : existing.riskLevel,
      isPhishing: incoming.isPhishing || existing.isPhishing,
      modelVersion: incoming.modelVersion.isNotEmpty ? incoming.modelVersion : existing.modelVersion,
      featuresUsed: preservedFeaturesUsed,
      featuresExtracted: preservedFeaturesUsed,
      featureDict: preservedFeatures,
      indicators: finalIndicators,
      highlights: finalHighlights,
      scanSource: finalScanSource,
      sourceType: finalSourceType,
      sender: finalSender,
      messageExcerpt: finalExcerpt,
      timestamp: incoming.timestamp.isNotEmpty ? incoming.timestamp : existing.timestamp,
    );
  }

  /// Save Scan with strict feature preservation
  static Future<void> saveScan(ScanModel scan) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> rawList = prefs.getStringList(scanKey) ?? [];

    ScanModel scanToSave = scan;
    final normIncoming = normalizeUrl(scan.url);

    // Look for existing scan to merge without losing 30-feature data
    int existingIndex = -1;
    for (int i = 0; i < rawList.length; i++) {
      try {
        final decoded = jsonDecode(rawList[i]);
        final existingScan = ScanModel.fromJson(decoded);
        final normExisting = normalizeUrl(existingScan.url);
        final idMatch = scan.id.isNotEmpty && existingScan.id.isNotEmpty && scan.id == existingScan.id;
        final urlMatch = normIncoming.isNotEmpty && normIncoming == normExisting;

        if (idMatch || urlMatch) {
          existingIndex = i;
          scanToSave = mergeScans(existingScan, scan);
          break;
        }
      } catch (_) {}
    }

    if (existingIndex >= 0) {
      rawList.removeAt(existingIndex);
    }

    rawList.insert(0, jsonEncode(scanToSave.toJson()));

    // Keep latest 50
    if (rawList.length > 50) {
      rawList = rawList.sublist(0, 50);
    }

    await prefs.setStringList(scanKey, rawList);
  }

  /// Get recent scans
  static Future<List<ScanModel>> getRecentScans() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> rawList = prefs.getStringList(scanKey) ?? [];

    List<ScanModel> scans = [];
    for (var str in rawList) {
      try {
        scans.add(ScanModel.fromJson(jsonDecode(str)));
      } catch (_) {}
    }
    return scans;
  }

  /// Get threat scans (phishing & suspicious)
  static Future<List<ScanModel>> getThreatScans() async {
    final all = await getRecentScans();
    return all.where((s) => s.isPhishing || s.riskScore >= 35).toList();
  }

  /// Clear all stored scans
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(scanKey);
    await prefs.remove(legacyKey);
  }

  // --- Backwards Compatibility Helpers ---

  static Future<void> saveIncident(String url) async {
    final scan = ScanModel(
      id: '',
      url: url,
      normalizedUrl: url,
      domain: '',
      prediction: 'phishing',
      label: 'Phishing',
      confidence: 0.95,
      riskScore: 90,
      riskLevel: 'Critical',
      isPhishing: true,
      modelVersion: '1.0.0',
      featuresUsed: 30,
      indicators: ['Reported incident'],
      highlights: [],
      timestamp: DateTime.now().toIso8601String(),
    );
    await saveScan(scan);
  }

  static Future<List<IncidentModel>> getIncidents() async {
    final scans = await getRecentScans();
    return scans.map((s) => IncidentModel(
      url: s.url,
      time: DateTime.tryParse(s.timestamp) ?? DateTime.now(),
    )).toList();
  }

  static Future<void> clearIncidents() async {
    await clearAll();
  }

  static Future<IncidentModel?> getLatestIncident() async {
    final list = await getIncidents();
    if (list.isEmpty) return null;
    return list.first;
  }
}