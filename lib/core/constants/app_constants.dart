class AppConstants {
  static const String appName = "TitanShield";
  static const String appTagline = "Stay Alert. Stay Secure.";
  static const String appDescription = "An AI Integrated System for Real-Time Phishing Detection, Digital Safety, and Smart Cybercrime Reporting";
  static const String appVersion = "1.0.0";

  // Production API Configuration (Hugging Face Space)
  static const String productionBaseUrl = "https://ai-sridhar-titanshield-api.hf.space";
  static const String defaultProductionHost = productionBaseUrl; // Backward compatibility
  static const String serverUrlPrefKey = "titanshield_api_base_url";


  // Categories for Cybercrime reporting
  static const List<String> cybercrimeCategories = [
    "Phishing",
    "Online Fraud",
    "Account Compromise",
    "UPI/Payment Fraud",
    "Identity Theft",
    "Suspicious Link",
    "Other"
  ];
}
