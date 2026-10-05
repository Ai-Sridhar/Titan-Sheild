import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/scan_model.dart';
import '../services/api_service.dart';
import '../services/incident_service.dart';

/// Central reactive repository for scan data and security statistics across TitanShield.
/// Acts as the single source of truth for all manual scans and automatic SMS scans.
/// Strictly fulfills Part 3, Part 22, and Part 33 (Global Automatic UI Update).
class ScanRepository extends ChangeNotifier {
  static final ScanRepository instance = ScanRepository._internal();
  ScanRepository._internal();

  List<ScanModel> _scans = [];
  int _activeCases = 0;
  bool _isLoading = false;
  bool _isInitialized = false;

  List<ScanModel> get scans => List.unmodifiable(_scans);
  int get totalScans => _scans.length;
  int get threatCount => _scans.where((s) => s.isPhishing || s.riskScore >= 35).length;
  int get safeCount => _scans.where((s) => !s.isPhishing && s.riskScore < 35).length;
  int get activeCases => _activeCases;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;

  /// Initialize the repository with both local offline cache and remote backend scans
  Future<void> init() async {
    if (_isInitialized && _scans.isNotEmpty) return;
    await refresh();
  }

  /// Synchronize and refresh scans from both remote API and local storage
  Future<void> refresh() async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Fetch remote backend scans
      List<ScanModel> remoteScans = [];
      try {
        remoteScans = await ApiService.getScans(limit: 50);
      } catch (e) {
        debugPrint('[ScanRepository] Remote scans fetch notice: $e');
      }

      // 2. Fetch local incident scans (includes SMS-detected scans and offline items)
      List<ScanModel> localScans = [];
      try {
        localScans = await IncidentService.getRecentScans();
      } catch (e) {
        debugPrint('[ScanRepository] Local scans fetch notice: $e');
      }

      // 3. Fetch cases count
      try {
        final cases = await ApiService.getCases();
        _activeCases = cases.length;
      } catch (_) {}

      // 4. Merge uniquely preserving the newest version and complete 30-feature dict
      final Map<String, ScanModel> mergedMap = {};
      // Add remote scans first
      for (final s in remoteScans) {
        if (s.url.isNotEmpty) {
          final normUrl = IncidentService.normalizeUrl(s.url);
          mergedMap[normUrl] = s;
        }
      }
      // Add local scans (overlaying, strictly keeping local metadata and 30-feature dict)
      for (final s in localScans) {
        if (s.url.isNotEmpty) {
          final normUrl = IncidentService.normalizeUrl(s.url);
          final existing = mergedMap[normUrl];
          if (existing != null) {
            mergedMap[normUrl] = IncidentService.mergeScans(existing, s);
          } else {
            mergedMap[normUrl] = s;
          }
        }
      }

      _scans = mergedMap.values.toList();
      _isInitialized = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Instantly records a new scan (from manual scanner or automatic SMS link detection).
  /// Updates local storage, prepends to in-memory state, and immediately notifies all UI listeners.
  /// Strictly preserves 30 features and richer metadata if already recorded.
  Future<void> recordScan(ScanModel scan) async {
    final normIncoming = IncidentService.normalizeUrl(scan.url);
    ScanModel scanToRecord = scan;

    // Check if an existing in-memory scan matches to preserve features
    final existingIndex = _scans.indexWhere((s) =>
        (scan.id.isNotEmpty && s.id.isNotEmpty && s.id == scan.id) ||
        (normIncoming.isNotEmpty && IncidentService.normalizeUrl(s.url) == normIncoming));

    if (existingIndex >= 0) {
      scanToRecord = IncidentService.mergeScans(_scans[existingIndex], scan);
      _scans.removeAt(existingIndex);
    }

    // 1. Save to local storage for instant offline access and persistence
    try {
      await IncidentService.saveScan(scanToRecord);
    } catch (e) {
      debugPrint('[ScanRepository] Error persisting scan locally: $e');
    }

    // 2. Insert at index 0
    _scans.insert(0, scanToRecord);

    // 3. Immediately notify all listening screens (Dashboard, Alerts, History)
    notifyListeners();
  }

  /// Get scan by ID or URL (with URL normalization fallback)
  ScanModel? getScan(String identifier) {
    if (identifier.isEmpty) return null;
    final norm = IncidentService.normalizeUrl(identifier);
    try {
      return _scans.firstWhere((s) =>
          s.id == identifier ||
          s.url == identifier ||
          (norm.isNotEmpty && IncidentService.normalizeUrl(s.url) == norm));
    } catch (_) {
      return null;
    }
  }

  /// Clear repository state (on sign out)
  void clear() {
    _scans = [];
    _activeCases = 0;
    _isInitialized = false;
    notifyListeners();
  }
}
