class AppConfig {
  AppConfig._();

  static const String defaultApiBaseUrl = 'http://10.0.2.2:8000/api/v1';
  static const Duration apiRequestTimeout = Duration(seconds: 15);

  static const String apiBaseUrl = String.fromEnvironment(
    'DUFUTH_API_BASE_URL',
    defaultValue: defaultApiBaseUrl,
  );

  static bool get usesAndroidEmulatorLoopback =>
      apiBaseUrl.contains('10.0.2.2');

  static bool get usesPrivateLanBaseUrl {
    final host = Uri.tryParse(apiBaseUrl)?.host ?? '';
    return host.startsWith('192.168.') ||
        host.startsWith('10.') ||
        RegExp(r'^172\.(1[6-9]|2\d|3[0-1])\.').hasMatch(host);
  }
}
