class ComplaintModel {
  final String id;
  final String category;
  final String complainantName;
  final String complainantEmail;
  final String? complainantPhone;
  final String? incidentDate;
  final String? suspectUrl;
  final String description;
  final double financialLoss;
  final List<String> evidenceIds;
  final String status;
  final String? caseId;
  final String? firDraftId;
  final String createdAt;
  final String updatedAt;

  ComplaintModel({
    required this.id,
    required this.category,
    required this.complainantName,
    required this.complainantEmail,
    this.complainantPhone,
    this.incidentDate,
    this.suspectUrl,
    required this.description,
    required this.financialLoss,
    required this.evidenceIds,
    required this.status,
    this.caseId,
    this.firDraftId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ComplaintModel.fromJson(Map<String, dynamic> json) {
    return ComplaintModel(
      id: json['id'] ?? '',
      category: json['category'] ?? 'Phishing',
      complainantName: json['complainant_name'] ?? '',
      complainantEmail: json['complainant_email'] ?? '',
      complainantPhone: json['complainant_phone'],
      incidentDate: json['incident_date'],
      suspectUrl: json['suspect_url'],
      description: json['description'] ?? '',
      financialLoss: (json['financial_loss'] as num?)?.toDouble() ?? 0.0,
      evidenceIds: List<String>.from(json['evidence_ids'] ?? []),
      status: json['status'] ?? 'Draft',
      caseId: json['case_id'],
      firDraftId: json['fir_draft_id'],
      createdAt: json['created_at'] ?? DateTime.now().toIso8601String(),
      updatedAt: json['updated_at'] ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category,
      'complainant_name': complainantName,
      'complainant_email': complainantEmail,
      'complainant_phone': complainantPhone,
      'incident_date': incidentDate,
      'suspect_url': suspectUrl,
      'description': description,
      'financial_loss': financialLoss,
      'evidence_ids': evidenceIds,
      'status': status,
      'case_id': caseId,
      'fir_draft_id': firDraftId,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
