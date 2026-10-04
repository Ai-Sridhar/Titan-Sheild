class IncidentModel {
  final String url;
  final DateTime time;

  IncidentModel({
    required this.url,
    required this.time,
  });

  Map<String, dynamic> toJson() {
    return {
      "url": url,
      "time": time.toIso8601String(),
    };
  }

  factory IncidentModel.fromJson(Map<String, dynamic> json) {
    return IncidentModel(
      url: json["url"],
      time: DateTime.parse(json["time"]),
    );
  }
}