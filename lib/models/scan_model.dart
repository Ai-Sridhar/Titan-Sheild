class ScanModel {
  final String id;
  final String url;
  final String normalizedUrl;
  final String domain;
  final String prediction;
  final String label;
  final double confidence;
  final int riskScore;
  final String riskLevel;
  final bool isPhishing;
  final String modelVersion;
  final int featuresUsed;
  final int featuresExtracted;
  final List<String> indicators;
  final List<String> highlights;
  final Map<String, int> featureDict;
  final String timestamp;

  final String scanSource; // 'manual' or 'notification'
  final String sourceType; // 'manual' or 'sms'
  final String? sender; // e.g. 'BANK'
  final String? messageExcerpt; // Concise truncated SMS snippet (max 120-160 chars)

  ScanModel({
    required this.id,
    required this.url,
    required this.normalizedUrl,
    required this.domain,
    required this.prediction,
    required this.label,
    required this.confidence,
    required this.riskScore,
    required this.riskLevel,
    required this.isPhishing,
    required this.modelVersion,
    required this.featuresUsed,
    int? featuresExtracted,
    required this.indicators,
    required this.highlights,
    Map<String, int>? featureDict,
    required this.timestamp,
    String? scanSource,
    String? sourceType,
    this.sender,
    this.messageExcerpt,
  })  : featuresExtracted = featuresExtracted ?? featuresUsed,
        featureDict = featureDict ?? const {},
        scanSource = scanSource ??
            ((sourceType == 'sms' ||
                    sourceType == 'mms' ||
                    sourceType == 'rcs' ||
                    sourceType == 'messaging_unknown')
                ? 'notification'
                : 'manual'),
        sourceType = sourceType ?? 'manual';

  /// Whether this scan originated from a messaging application notification (SMS, MMS, RCS, etc.)
  bool get isMessaging =>
      scanSource == 'notification' ||
      sourceType == 'sms' ||
      sourceType == 'mms' ||
      sourceType == 'rcs' ||
      sourceType == 'messaging_unknown';

  /// Clean display label for the source (e.g. 'SMS', 'MMS', 'RCS', 'Messaging', 'Manual')
  String get sourceDisplayLabel {
    switch (sourceType.toLowerCase()) {
      case 'sms':
        return 'SMS';
      case 'mms':
        return 'MMS';
      case 'rcs':
        return 'RCS';
      case 'messaging_unknown':
        return 'Messaging';
      default:
        return scanSource == 'notification' ? 'Messaging' : 'Manual';
    }
  }

  String get sourceTypeName => sourceDisplayLabel;

  ScanModel copyWith({
    String? id,
    String? url,
    String? normalizedUrl,
    String? domain,
    String? prediction,
    String? label,
    double? confidence,
    int? riskScore,
    String? riskLevel,
    bool? isPhishing,
    String? modelVersion,
    int? featuresUsed,
    int? featuresExtracted,
    List<String>? indicators,
    List<String>? highlights,
    Map<String, int>? featureDict,
    String? timestamp,
    String? scanSource,
    String? sourceType,
    String? sender,
    String? messageExcerpt,
  }) {
    return ScanModel(
      id: id ?? this.id,
      url: url ?? this.url,
      normalizedUrl: normalizedUrl ?? this.normalizedUrl,
      domain: domain ?? this.domain,
      prediction: prediction ?? this.prediction,
      label: label ?? this.label,
      confidence: confidence ?? this.confidence,
      riskScore: riskScore ?? this.riskScore,
      riskLevel: riskLevel ?? this.riskLevel,
      isPhishing: isPhishing ?? this.isPhishing,
      modelVersion: modelVersion ?? this.modelVersion,
      featuresUsed: featuresUsed ?? this.featuresUsed,
      featuresExtracted: featuresExtracted ?? this.featuresExtracted,
      indicators: indicators ?? this.indicators,
      highlights: highlights ?? this.highlights,
      featureDict: featureDict ?? this.featureDict,
      timestamp: timestamp ?? this.timestamp,
      scanSource: scanSource ?? this.scanSource,
      sourceType: sourceType ?? this.sourceType,
      sender: sender ?? this.sender,
      messageExcerpt: messageExcerpt ?? this.messageExcerpt,
    );
  }

  factory ScanModel.fromJson(Map<String, dynamic> json) {
    // Safely parse feature_dict
    final Map<String, int> parsedFeatures = {};
    if (json['feature_dict'] is Map) {
      (json['feature_dict'] as Map).forEach((key, val) {
        if (key != null) {
          final intVal = (val is num) ? val.toInt() : int.tryParse(val.toString()) ?? 0;
          parsedFeatures[key.toString()] = intVal;
        }
      });
    }

    final int fUsed = (json['features_used'] as num?)?.toInt() ??
        (json['features_extracted'] as num?)?.toInt() ??
        (parsedFeatures.isNotEmpty ? parsedFeatures.length : 30);
    final int fExtracted = (json['features_extracted'] as num?)?.toInt() ?? fUsed;

    return ScanModel(
      id: json['id']?.toString() ?? '',
      url: json['url']?.toString() ?? '',
      normalizedUrl: json['normalized_url']?.toString() ?? json['url']?.toString() ?? '',
      domain: json['domain']?.toString() ?? '',
      prediction: json['prediction']?.toString().toLowerCase() ?? 'unknown',
      label: json['label']?.toString() ?? 'Unknown',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      riskScore: (json['risk_score'] as num?)?.toInt() ?? 0,
      riskLevel: json['risk_level']?.toString() ?? 'Low',
      isPhishing: json['is_phishing'] == true ||
          (json['prediction']?.toString().toLowerCase() == 'phishing'),
      modelVersion: json['model_version']?.toString() ?? '1.0.0',
      featuresUsed: fUsed,
      featuresExtracted: fExtracted,
      indicators: json['indicators'] is List
          ? (json['indicators'] as List).map((e) => e.toString()).toList()
          : <String>[],
      highlights: json['highlights'] is List
          ? (json['highlights'] as List).map((e) => e.toString()).toList()
          : <String>[],
      featureDict: parsedFeatures,
      timestamp: json['timestamp']?.toString() ?? DateTime.now().toIso8601String(),
      scanSource: json['scan_source']?.toString() ?? json['source']?.toString(),
      sourceType: json['source_type']?.toString(),
      sender: json['sender']?.toString(),
      messageExcerpt: json['message_excerpt']?.toString() ?? json['message']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'url': url,
      'normalized_url': normalizedUrl,
      'domain': domain,
      'prediction': prediction,
      'label': label,
      'confidence': confidence,
      'risk_score': riskScore,
      'risk_level': riskLevel,
      'is_phishing': isPhishing,
      'model_version': modelVersion,
      'features_used': featuresUsed,
      'features_extracted': featuresExtracted,
      'indicators': indicators,
      'highlights': highlights,
      'feature_dict': featureDict,
      'timestamp': timestamp,
      'scan_source': scanSource,
      'source_type': sourceType,
      if (sender != null) 'sender': sender,
      if (messageExcerpt != null) 'message_excerpt': messageExcerpt,
    };
  }

  /// Logical categorization of the 30 UCI Canonical Features (Part 8 requirement)
  static const Map<String, List<String>> featureGroups = {
    'URL Structure': [
      'UsingIP',
      'LongURL',
      'ShortURL',
      'Symbol@',
      'Redirecting//',
      'PrefixSuffix-',
      'SubDomains',
    ],
    'Protocol & Security': [
      'HTTPS',
      'HTTPSDomainURL',
      'NonStdPort',
    ],
    'Domain Intelligence': [
      'DomainRegLen',
      'AgeofDomain',
      'DNSRecording',
      'WebsiteTraffic',
      'PageRank',
      'GoogleIndex',
    ],
    'Page / Content Signals': [
      'Favicon',
      'RequestURL',
      'AnchorURL',
      'LinksInScriptTags',
      'ServerFormHandler',
      'InfoEmail',
      'AbnormalURL',
    ],
    'Behavior Signals': [
      'WebsiteForwarding',
      'StatusBarCust',
      'DisableRightClick',
      'UsingPopupWindow',
      'IframeRedirection',
    ],
    'External / Reputation Signals': [
      'LinksPointingToPage',
      'StatsReport',
    ],
  };

  /// Interpret the UCI benchmark feature value according to feature_schema.json
  /// Returns actual backend value and canonical interpretation
  static String getFeatureMeaning(int? value) {
    if (value == null) return 'Unknown';
    if (value == 1) return '1 — Legitimate / Safe';
    if (value == 0) return '0 — Neutral / Suspicious';
    if (value == -1) return '-1 — Phishing / Malicious';
    return '$value';
  }

  /// Concise display string for the raw feature value
  static String getRawValueDisplay(int? value) {
    if (value == null) return 'Unknown';
    return '$value';
  }
}
