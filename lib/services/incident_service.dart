import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/scan_model.dart';
import '../models/incident_model.dart';

class IncidentService {
  static const String scanKey = "titanshield_recent_scans";
  static const String legacyKey = "phishing_incidents";

  /// Save Scan
  static Future<void> saveScan(ScanModel scan) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> rawList = prefs.getStringList(scanKey) ?? [];

    // Avoid duplicates at top
    rawList.removeWhere((item) {
      try {
        final decoded = jsonDecode(item);
        return decoded['url'] == scan.url;
      } catch (_) {
        return false;
      }
    });

    rawList.insert(0, jsonEncode(scan.toJson()));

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