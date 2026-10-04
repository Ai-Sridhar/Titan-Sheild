class UserProfile {
  final String uid;
  final String fullName;
  final String email;
  final String? phone;
  final String? city;
  final String? state;
  final String? country;
  final String preferredLanguage;
  final String themeMode; // 'system', 'light', 'dark'
  final bool notificationMonitoring;
  final bool threatAlerts;
  final bool evidenceAutoSave;
  final String alertLevel; // 'all', 'high_critical', 'critical_only'
  final bool profileCompleted;
  final String createdAt;
  final String updatedAt;

  UserProfile({
    required this.uid,
    required this.fullName,
    required this.email,
    this.phone,
    this.city,
    this.state,
    this.country,
    this.preferredLanguage = 'English',
    this.themeMode = 'dark',
    this.notificationMonitoring = true,
    this.threatAlerts = true,
    this.evidenceAutoSave = true,
    this.alertLevel = 'all',
    this.profileCompleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      uid: json['uid'] ?? '',
      fullName: json['fullName'] ?? json['full_name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'],
      city: json['city'],
      state: json['state'],
      country: json['country'],
      preferredLanguage: json['preferredLanguage'] ?? json['preferred_language'] ?? 'English',
      themeMode: json['themeMode'] ?? json['theme_mode'] ?? 'dark',
      notificationMonitoring: json['notificationMonitoring'] ?? json['notification_monitoring'] ?? true,
      threatAlerts: json['threatAlerts'] ?? json['threat_alerts'] ?? true,
      evidenceAutoSave: json['evidenceAutoSave'] ?? json['evidence_auto_save'] ?? true,
      alertLevel: json['alertLevel'] ?? json['alert_level'] ?? 'all',
      profileCompleted: json['profileCompleted'] ?? json['profile_completed'] ?? false,
      createdAt: json['createdAt'] ?? json['created_at'] ?? DateTime.now().toIso8601String(),
      updatedAt: json['updatedAt'] ?? json['updated_at'] ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'city': city,
      'state': state,
      'country': country,
      'preferredLanguage': preferredLanguage,
      'themeMode': themeMode,
      'notificationMonitoring': notificationMonitoring,
      'threatAlerts': threatAlerts,
      'evidenceAutoSave': evidenceAutoSave,
      'alertLevel': alertLevel,
      'profileCompleted': profileCompleted,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? city,
    String? state,
    String? country,
    String? preferredLanguage,
    String? themeMode,
    bool? notificationMonitoring,
    bool? threatAlerts,
    bool? evidenceAutoSave,
    String? alertLevel,
    bool? profileCompleted,
  }) {
    return UserProfile(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      themeMode: themeMode ?? this.themeMode,
      notificationMonitoring: notificationMonitoring ?? this.notificationMonitoring,
      threatAlerts: threatAlerts ?? this.threatAlerts,
      evidenceAutoSave: evidenceAutoSave ?? this.evidenceAutoSave,
      alertLevel: alertLevel ?? this.alertLevel,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      createdAt: createdAt,
      updatedAt: DateTime.now().toIso8601String(),
    );
  }
}
