class EvidenceModel {
  final String id;
  final String? scanId;
  final String url;
  final String riskLevel;
  final int riskScore;
  final String source;
  final String? notes;
  final String? fileName;
  final String createdAt;

  EvidenceModel({
    required this.id,
    this.scanId,
    required this.url,
    required this.riskLevel,
    required this.riskScore,
    required this.source,
    this.notes,
    this.fileName,
    required this.createdAt,
  });

  factory EvidenceModel.fromJson(Map<String, dynamic> json) {
    return EvidenceModel(
      id: json['id'] ?? '',
      scanId: json['scan_id'],
      url: json['url'] ?? '',
      riskLevel: json['risk_level'] ?? 'High',
      riskScore: (json['risk_score'] as num?)?.toInt() ?? 0,
      source: json['source'] ?? 'Manual Scan',
      notes: json['notes'],
      fileName: json['file_name'],
      createdAt: json['created_at'] ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'scan_id': scanId,
      'url': url,
      'risk_level': riskLevel,
      'risk_score': riskScore,
      'source': source,
      'notes': notes,
      'file_name': fileName,
      'created_at': createdAt,
    };
  }
}
