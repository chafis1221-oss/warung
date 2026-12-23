class AppConfig {
  static const String appName = 'Warung Mama Fahri';
  static const String version = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0',
  );
  static const String defaultBaseUrl = 'http://192.168.1.21:8089';

  static const Duration healthTimeout = Duration(milliseconds: 2500);
  static const Duration versionTimeout = Duration(milliseconds: 2500);
  static const Duration requestTimeout = Duration(seconds: 8);
  static const Duration uploadTimeout = Duration(seconds: 30);
  static const Duration syncInterval = Duration(seconds: 60);
  static const Duration searchDebounce = Duration(milliseconds: 220);
  static const String productColumnsKey = 'product_columns';
  static const int defaultProductColumns = 2;

  static String normalizeBaseUrl(String raw) {
    var value = raw.trim();
    if (value.isEmpty) return defaultBaseUrl;
    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      value = 'http://$value';
    }
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }

  static bool isValidBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.contains(' ')) return false;
    if (trimmed.contains('://') &&
        !trimmed.startsWith('http://') &&
        !trimmed.startsWith('https://')) {
      return false;
    }
    final normalized = normalizeBaseUrl(trimmed);
    final uri = Uri.tryParse(normalized);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }
}
