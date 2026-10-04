class FirDraftModel {
  final String id;
  final String complaintId;
  final String draftTitle;
  final List<String> sectionsInvoked;
  final String firContent;
  final String disclaimer;
  final String modelUsed;
  final String createdAt;
  final String updatedAt;

  FirDraftModel({
    required this.id,
    required this.complaintId,
    required this.draftTitle,
    required this.sectionsInvoked,
    required this.firContent,
    required this.disclaimer,
    required this.modelUsed,
    required this.createdAt,
    required this.updatedAt,
  });

  factory FirDraftModel.fromJson(Map<String, dynamic> json) {
    return FirDraftModel(
      id: json['id'] ?? '',
      complaintId: json['complaint_id'] ?? '',
      draftTitle: json['draft_title'] ?? '',
      sectionsInvoked: List<String>.from(json['sections_invoked'] ?? []),
      firContent: json['fir_content'] ?? '',
      disclaimer: json['disclaimer'] ?? 'AI-Assisted Draft — Review Before Submission',
      modelUsed: json['model_used'] ?? 'TitanShield Legal Forensics Engine v1.0',
      createdAt: json['created_at'] ?? DateTime.now().toIso8601String(),
      updatedAt: json['updated_at'] ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'complaint_id': complaintId,
      'draft_title': draftTitle,
      'sections_invoked': sectionsInvoked,
      'fir_content': firContent,
      'disclaimer': disclaimer,
      'model_used': modelUsed,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
