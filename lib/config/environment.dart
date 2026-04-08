class Environment {
  // Dynamic base URL resolution: allows override via --dart-define=API_BASE_URL
  static String get baseUrl {
    // const override = String.fromEnvironment('API_BASE_URL');
    // return 'http://10.0.2.2:8000/api'; // Android emulator special host
    // From Android emulator: Use http://10.0.2.2:8000
    // return 'http://localhost:8000/api'; // iOS simulator / macOS / others
    return 'http://192.168.1.46:8000/api'; // Real devic
    // return 'https://bounded.world/api'; // Production URL
    // return 'http://169.254.115.70:8000/api';   // Honor
  }

  // WebSocket base URL (converts http to ws)
  static String get wsBaseUrl {
    final httpUrl = baseUrl.replaceFirst('/api', ''); // Remove /api suffix
    if (httpUrl.startsWith('https://')) {
      return httpUrl.replaceFirst('https://', 'wss://');
    } else if (httpUrl.startsWith('http://')) {
      return httpUrl.replaceFirst('http://', 'ws://');
    }
    return 'ws://192.168.1.99:8000'; // Fallback
    // return 'ws://169.254.115.70:8000'; // Honor
  }

  // API endpoints
  static String get authTokenEndpoint => '$baseUrl/auth-token/';
  static String get usersEndpoint => '$baseUrl/users/';
  static String get referenceImagesEndpoint => '$baseUrl/reference-images/';
  static String get faceVerificationEndpoint => '$baseUrl/reference-images/verify-face/';

  // Agora App ID — replace with your App ID from https://console.agora.io/
  // Or pass via: flutter run --dart-define=AGORA_APP_ID=your_app_id
  static const String agoraAppId = String.fromEnvironment(
    'AGORA_APP_ID',
    defaultValue: '',
  );

  // Agora token endpoint (optional – only needed when App Certificate is enabled)
  static String get agoraTokenEndpoint => '$baseUrl/agora-token/';

  // Environment type
  static bool get isDevelopment => baseUrl.contains('localhost') || baseUrl.contains('192.168.') || baseUrl.contains('10.0.2.2');
  static bool get isProduction => !isDevelopment;
}
