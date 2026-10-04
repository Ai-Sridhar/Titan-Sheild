import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../models/scan_model.dart';
import '../models/evidence_model.dart';
import '../models/complaint_model.dart';
import '../models/fir_model.dart';
import '../models/case_model.dart';
import 'auth_service.dart';

/// Production API Service connected to Hugging Face ZeroGPU TitanShield Space
class ApiService {
  static const Duration timeoutDuration = Duration(seconds: 15);

  /// Always defaults to the deployed Hugging Face production Space
  static String get defaultHost => AppConstants.productionBaseUrl;

  /// Get current configured API Base URL
  static Future<String> getBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(AppConstants.serverUrlPrefKey);
      if (saved != null && saved.trim().isNotEmpty) {
        return saved.trim();
      }
    } catch (_) {}
    return defaultHost;
  }

  /// Set custom API Base URL (if user configures in Profile)
  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.serverUrlPrefKey, url.trim());
  }

  /// Build standard headers with Firebase ID Bearer token
  static Future<Map<String, String>> _getHeaders({bool forceTokenRefresh = false}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    final token = await AuthService.getIdToken(forceRefresh: forceTokenRefresh);
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  /// Format user-friendly network and API error messages (Part 16)
  static String _formatError(dynamic error, int? statusCode) {
    if (error is SocketException) {
      return "Unable to connect to TitanShield server. Please check your internet connection.";
    }
    if (error is TimeoutException) {
      return "Connection timed out. TitanShield backend is initializing or under high load. Please retry.";
    }
    if (statusCode != null) {
      switch (statusCode) {
        case 401:
          return "Session expired or unauthorized. Please re-login to authenticate.";
        case 403:
          return "Access forbidden. Your account does not have permission for this resource.";
        case 404:
          return "The requested security record was not found.";
        case 422:
          return "Invalid request data. Please verify the URL or input parameters.";
        case 429:
          return "Rate limit reached. Please wait a moment before sending more requests.";
        case 500:
        case 502:
        case 503:
          return "TitanShield backend error. Please try again shortly.";
      }
    }
    return error.toString().replaceAll("Exception: ", "").trim();
  }

  /// System health check against production /api/v1/health
  static Future<Map<String, dynamic>> checkHealth() async {
    final baseUrl = await getBaseUrl();
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/api/v1/health'),
      ).timeout(const Duration(seconds: 8));

      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
      return {
        'status': 'degraded',
        'statusCode': res.statusCode,
        'model_loaded': false,
      };
    } catch (e) {
      debugPrint('[ApiService] Health check failed: $e');
      return {
        'status': 'disconnected',
        'error': _formatError(e, null),
        'model_loaded': false,
      };
    }
  }

  /// Scan a single URL for phishing threats via real GradientBoostingClassifier
  static Future<ScanModel> scanUrl(String url, {String source = 'manual'}) async {
    final baseUrl = await getBaseUrl();
    var headers = await _getHeaders();

    try {
      var res = await http.post(
        Uri.parse('$baseUrl/api/v1/scan'),
        headers: headers,
        body: jsonEncode({'url': url.trim(), 'source': source}),
      ).timeout(timeoutDuration);

      if (res.statusCode == 401) {
        // Refresh token and retry once
        headers = await _getHeaders(forceTokenRefresh: true);
        res = await http.post(
          Uri.parse('$baseUrl/api/v1/scan'),
          headers: headers,
          body: jsonEncode({'url': url.trim(), 'source': source}),
        ).timeout(timeoutDuration);
      }

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return ScanModel.fromJson(data);
      } else {
        String message = 'Scan failed';
        try {
          final err = jsonDecode(res.body);
          message = err['detail'] ?? err['message'] ?? message;
        } catch (_) {}
        throw Exception(_formatError(message, res.statusCode));
      }
    } catch (e) {
      debugPrint('[ApiService] Scan error: $e');
      throw Exception(_formatError(e, null));
    }
  }

  /// Get recent scans scoped to authenticated Firebase UID
  static Future<List<ScanModel>> getScans({int limit = 50}) async {
    final baseUrl = await getBaseUrl();
    var headers = await _getHeaders();

    try {
      var res = await http.get(
        Uri.parse('$baseUrl/api/v1/scans?limit=$limit'),
        headers: headers,
      ).timeout(timeoutDuration);

      if (res.statusCode == 401) {
        headers = await _getHeaders(forceTokenRefresh: true);
        res = await http.get(
          Uri.parse('$baseUrl/api/v1/scans?limit=$limit'),
          headers: headers,
        ).timeout(timeoutDuration);
      }

      if (res.statusCode == 200) {
        final List list = jsonDecode(res.body);
        return list.map((item) => ScanModel.fromJson(item)).toList();
      } else {
        debugPrint('[ApiService] getScans non-200: ${res.statusCode}');
      }
    } catch (e) {
      debugPrint('[ApiService] Get scans error: $e');
    }
    return [];
  }

  /// Get a single scan details by ID from /api/v1/scans/{id}
  static Future<ScanModel?> getScanById(String scanId) async {
    if (scanId.isEmpty) return null;
    final baseUrl = await getBaseUrl();
    var headers = await _getHeaders();

    try {
      var res = await http.get(
        Uri.parse('$baseUrl/api/v1/scans/$scanId'),
        headers: headers,
      ).timeout(timeoutDuration);

      if (res.statusCode == 401) {
        headers = await _getHeaders(forceTokenRefresh: true);
        res = await http.get(
          Uri.parse('$baseUrl/api/v1/scans/$scanId'),
          headers: headers,
        ).timeout(timeoutDuration);
      }

      if (res.statusCode == 200) {
        return ScanModel.fromJson(jsonDecode(res.body));
      }
    } catch (e) {
      debugPrint('[ApiService] Get scan details error: $e');
    }
    return null;
  }

  /// Save Preserved Evidence Record to Firestore
  static Future<EvidenceModel> saveEvidence(EvidenceModel evidence) async {
    final baseUrl = await getBaseUrl();
    var headers = await _getHeaders();

    try {
      var res = await http.post(
        Uri.parse('$baseUrl/api/v1/evidence'),
        headers: headers,
        body: jsonEncode({
          'scan_id': evidence.scanId,
          'url': evidence.url,
          'risk_level': evidence.riskLevel,
          'risk_score': evidence.riskScore,
          'source': evidence.source,
          'notes': evidence.notes,
          'file_name': evidence.fileName,
        }),
      ).timeout(timeoutDuration);

      if (res.statusCode == 401) {
        headers = await _getHeaders(forceTokenRefresh: true);
        res = await http.post(
          Uri.parse('$baseUrl/api/v1/evidence'),
          headers: headers,
          body: jsonEncode({
            'scan_id': evidence.scanId,
            'url': evidence.url,
            'risk_level': evidence.riskLevel,
            'risk_score': evidence.riskScore,
            'source': evidence.source,
            'notes': evidence.notes,
            'file_name': evidence.fileName,
          }),
        ).timeout(timeoutDuration);
      }

      if (res.statusCode == 200) {
        return EvidenceModel.fromJson(jsonDecode(res.body));
      } else {
        throw Exception(_formatError('Failed to preserve evidence (${res.statusCode})', res.statusCode));
      }
    } catch (e) {
      debugPrint('[ApiService] Save evidence error: $e');
      throw Exception(_formatError(e, null));
    }
  }

  /// Get user's evidence records
  static Future<List<EvidenceModel>> getEvidence() async {
    final baseUrl = await getBaseUrl();
    var headers = await _getHeaders();

    try {
      var res = await http.get(
        Uri.parse('$baseUrl/api/v1/evidence'),
        headers: headers,
      ).timeout(timeoutDuration);

      if (res.statusCode == 401) {
        headers = await _getHeaders(forceTokenRefresh: true);
        res = await http.get(
          Uri.parse('$baseUrl/api/v1/evidence'),
          headers: headers,
        ).timeout(timeoutDuration);
      }

      if (res.statusCode == 200) {
        final List list = jsonDecode(res.body);
        return list.map((item) => EvidenceModel.fromJson(item)).toList();
      }
    } catch (e) {
      debugPrint('[ApiService] Get evidence error: $e');
    }
    return [];
  }

  /// Delete Evidence record
  static Future<bool> deleteEvidence(String id) async {
    final baseUrl = await getBaseUrl();
    var headers = await _getHeaders();

    try {
      var res = await http.delete(
        Uri.parse('$baseUrl/api/v1/evidence/$id'),
        headers: headers,
      ).timeout(timeoutDuration);

      if (res.statusCode == 401) {
        headers = await _getHeaders(forceTokenRefresh: true);
        res = await http.delete(
          Uri.parse('$baseUrl/api/v1/evidence/$id'),
          headers: headers,
        ).timeout(timeoutDuration);
      }

      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] Delete evidence error: $e');
      return false;
    }
  }

  /// Create Cybercrime Complaint
  static Future<ComplaintModel> createComplaint(ComplaintModel complaint) async {
    final baseUrl = await getBaseUrl();
    var headers = await _getHeaders();

    try {
      var res = await http.post(
        Uri.parse('$baseUrl/api/v1/complaints'),
        headers: headers,
        body: jsonEncode({
          'category': complaint.category,
          'complainant_name': complaint.complainantName,
          'complainant_email': complaint.complainantEmail,
          'complainant_phone': complaint.complainantPhone,
          'incident_date': complaint.incidentDate,
          'suspect_url': complaint.suspectUrl,
          'description': complaint.description,
          'financial_loss': complaint.financialLoss,
          'evidence_ids': complaint.evidenceIds,
        }),
      ).timeout(timeoutDuration);

      if (res.statusCode == 401) {
        headers = await _getHeaders(forceTokenRefresh: true);
        res = await http.post(
          Uri.parse('$baseUrl/api/v1/complaints'),
          headers: headers,
          body: jsonEncode({
            'category': complaint.category,
            'complainant_name': complaint.complainantName,
            'complainant_email': complaint.complainantEmail,
            'complainant_phone': complaint.complainantPhone,
            'incident_date': complaint.incidentDate,
            'suspect_url': complaint.suspectUrl,
            'description': complaint.description,
            'financial_loss': complaint.financialLoss,
            'evidence_ids': complaint.evidenceIds,
          }),
        ).timeout(timeoutDuration);
      }

      if (res.statusCode == 200) {
        return ComplaintModel.fromJson(jsonDecode(res.body));
      } else {
        throw Exception(_formatError('Failed to create cybercrime complaint (${res.statusCode})', res.statusCode));
      }
    } catch (e) {
      debugPrint('[ApiService] Create complaint error: $e');
      throw Exception(_formatError(e, null));
    }
  }

  /// Get Complaints for current user
  static Future<List<ComplaintModel>> getComplaints() async {
    final baseUrl = await getBaseUrl();
    var headers = await _getHeaders();

    try {
      var res = await http.get(
        Uri.parse('$baseUrl/api/v1/complaints'),
        headers: headers,
      ).timeout(timeoutDuration);

      if (res.statusCode == 401) {
        headers = await _getHeaders(forceTokenRefresh: true);
        res = await http.get(
          Uri.parse('$baseUrl/api/v1/complaints'),
          headers: headers,
        ).timeout(timeoutDuration);
      }

      if (res.statusCode == 200) {
        final List list = jsonDecode(res.body);
        return list.map((item) => ComplaintModel.fromJson(item)).toList();
      }
    } catch (e) {
      debugPrint('[ApiService] Get complaints error: $e');
    }
    return [];
  }

  /// Generate AI-assisted FIR Draft
  static Future<FirDraftModel> generateFirDraft(String complaintId, {String? notes}) async {
    final baseUrl = await getBaseUrl();
    var headers = await _getHeaders();

    try {
      var res = await http.post(
        Uri.parse('$baseUrl/api/v1/complaints/$complaintId/fir-draft'),
        headers: headers,
        body: jsonEncode({'custom_notes': notes}),
      ).timeout(timeoutDuration);

      if (res.statusCode == 401) {
        headers = await _getHeaders(forceTokenRefresh: true);
        res = await http.post(
          Uri.parse('$baseUrl/api/v1/complaints/$complaintId/fir-draft'),
          headers: headers,
          body: jsonEncode({'custom_notes': notes}),
        ).timeout(timeoutDuration);
      }

      if (res.statusCode == 200) {
        return FirDraftModel.fromJson(jsonDecode(res.body));
      } else {
        throw Exception(_formatError('Failed to generate FIR draft (${res.statusCode})', res.statusCode));
      }
    } catch (e) {
      debugPrint('[ApiService] FIR generation error: $e');
      throw Exception(_formatError(e, null));
    }
  }

  /// Get Linked Cases
  static Future<List<CaseModel>> getCases() async {
    final baseUrl = await getBaseUrl();
    var headers = await _getHeaders();

    try {
      var res = await http.get(
        Uri.parse('$baseUrl/api/v1/cases'),
        headers: headers,
      ).timeout(timeoutDuration);

      if (res.statusCode == 401) {
        headers = await _getHeaders(forceTokenRefresh: true);
        res = await http.get(
          Uri.parse('$baseUrl/api/v1/cases'),
          headers: headers,
        ).timeout(timeoutDuration);
      }

      if (res.statusCode == 200) {
        final List list = jsonDecode(res.body);
        return list.map((item) => CaseModel.fromJson(item)).toList();
      }
    } catch (e) {
      debugPrint('[ApiService] Get cases error: $e');
    }
    return [];
  }
}