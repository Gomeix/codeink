import 'package:flutter/foundation.dart';

class ApiConfig {
  // Desenvolvimento:
  // - Web/Desktop: http://localhost:3000
  // - Android Emulator: http://10.0.2.2:3000
  // - Celular fisico: use --dart-define=API_BASE_URL=http://IP_DA_MAQUINA:3000
  static const _customUrl = String.fromEnvironment('API_BASE_URL');
  static const _webDesktopUrl = 'http://localhost:3000';
  static const _androidEmulatorUrl = 'http://10.0.2.2:3000';

  static String get baseUrl {
    if (_customUrl.isNotEmpty) return _customUrl;
    if (kIsWeb) return _webDesktopUrl;
    return defaultTargetPlatform == TargetPlatform.android
        ? _androidEmulatorUrl
        : _webDesktopUrl;
  }

  static String get login => '$baseUrl/auth/login';
  static String get register => '$baseUrl/auth/register';
  static String get staff => '$baseUrl/auth/staff';
  static String profile(int userId) => '$baseUrl/auth/profile/$userId';
  static String get bookings => '$baseUrl/bookings';
  static String get portfolio => '$baseUrl/portfolio';
}
