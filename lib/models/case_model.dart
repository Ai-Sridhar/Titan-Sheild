class CaseModel {
  final String id;
  final String complaintId;
  final String title;
  final String category;
  final String status;
  final double lossAmount;
  final String createdAt;
  final String updatedAt;

  CaseModel({
    required this.id,
    required this.complaintId,
    required this.title,
    required this.category,
    required this.status,
    required this.lossAmount,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CaseModel.fromJson(Map<String, dynamic> json) {
    return CaseModel(
      id: json['id'] ?? '',
      complaintId: json['complaint_id'] ?? '',
      title: json['title'] ?? '',
      category: json['category'] ?? 'Phishing',
      status: json['status'] ?? 'Draft',
      lossAmount: (json['loss_amount'] as num?)?.toDouble() ?? 0.0,
      createdAt: json['created_at'] ?? DateTime.now().toIso8601String(),
      updatedAt: json['updated_at'] ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'complaint_id': complaintId,
      'title': title,
      'category': category,
      'status': status,
      'loss_amount': lossAmount,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
