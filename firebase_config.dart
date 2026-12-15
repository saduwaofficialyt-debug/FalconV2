// Fill these 4 values from Firebase Console > Project settings.
// While they still start with YOUR_, the app runs in offline mode (no login, no store).
class FbCfg {
  static const String apiKey = 'YOUR_API_KEY';
  static const String appId = 'YOUR_APP_ID';
  static const String projectId = 'YOUR_PROJECT_ID';
  static const String messagingSenderId = 'YOUR_PROJECT_NUMBER';

  static bool get ready => !apiKey.startsWith('YOUR_');
}
