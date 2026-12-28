import 'package:crypto/crypto.dart';

/// Kebijakan keamanan murni: validasi input, transport, rute deep link, dan
/// parsing pin sertifikat. Tidak bergantung pada Flutter/Dio agar mudah diuji.
abstract final class SecurityPolicy {
  static const int minPasswordLength = 6;
  static const int maxPasswordLength = 128;
  static const int maxApiKeyLength = 512;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _routeSegment = RegExp(r'^[A-Za-z0-9_-]{1,64}$');
  static final RegExp _controlChars = RegExp(r'[\x00-\x1F\x7F]');
  static final RegExp _pinHex = RegExp(r'^[0-9a-f]{64}$');

  static bool isValidEmail(String value) {
    final email = value.trim();
    return email.length >= 5 &&
        email.length <= 254 &&
        _emailPattern.hasMatch(email);
  }

  static bool isValidPassword(String value) {
    return value.length >= minPasswordLength &&
        value.length <= maxPasswordLength;
  }

  static bool isValidApiKey(String value) {
    final key = value.trim();
    if (key.isEmpty || key.length > maxApiKeyLength) return false;
    return !RegExp(r'\s').hasMatch(key) && !_controlChars.hasMatch(key);
  }

  static bool isHttpsUrl(Uri uri) {
    return uri.scheme.toLowerCase() == 'https' && uri.host.isNotEmpty;
  }

  static bool isHostAllowed(Uri uri, Iterable<String> allowedHosts) {
    if (!isHttpsUrl(uri) || uri.userInfo.isNotEmpty) return false;
    final host = uri.host.toLowerCase();
    return allowedHosts.any((candidate) => candidate.toLowerCase() == host);
  }

  /// Rute deep link yang diizinkan. Query/fragment dibuang; rute asing,
  /// traversal (`..`), dan URL absolut ditolak menjadi `/`.
  static bool isAllowedRoute(String route) {
    if (!route.startsWith('/') || route.startsWith('//')) return false;
    if (route == '/') return true;
    if (route == '/asisten-ai' ||
        route == '/telemetry' ||
        route == '/keamanan' ||
        route == '/pengumuman') {
      return true;
    }
    const detailPrefix = '/pengumuman/';
    if (!route.startsWith(detailPrefix)) return false;
    final id = route.substring(detailPrefix.length);
    return _routeSegment.hasMatch(id);
  }

  static String safeRoute(String? raw) {
    final value = (raw ?? '/').trim();
    if (value.isEmpty) return '/';
    final normalized = value.startsWith('/') ? value : '/$value';
    if (normalized.startsWith('//')) return '/';
    final uri = Uri.tryParse(normalized);
    if (uri == null) return '/';
    final path = uri.path.isEmpty ? '/' : uri.path;
    return isAllowedRoute(path) ? path : '/';
  }

  /// Menerima daftar fingerprint SHA-256 sertifikat dipisah koma; format
  /// `AA:BB:` atau heksadesimal polos dinormalisasi menjadi 64 heksadesimal.
  static Set<String> parsePins(String raw) {
    final pins = <String>{};
    for (final item in raw.split(',')) {
      final normalized = item
          .trim()
          .toLowerCase()
          .replaceAll(':', '')
          .replaceAll(RegExp(r'\s'), '');
      if (_pinHex.hasMatch(normalized)) pins.add(normalized);
    }
    return pins;
  }

  static String sha256Hex(List<int> bytes) =>
      sha256.convert(bytes).toString().toLowerCase();
}

/// Pencocokan pin sertifikat memakai SHA-256 dari DER leaf certificate.
abstract final class CertificatePinningPolicy {
  static bool matches(Set<String> pins, List<int> derBytes) {
    if (pins.isEmpty) return true;
    final fingerprint = SecurityPolicy.sha256Hex(derBytes);
    return pins
        .map(
          (pin) => pin
              .trim()
              .toLowerCase()
              .replaceAll(':', '')
              .replaceAll(RegExp(r'\s'), ''),
        )
        .contains(fingerprint);
  }
}

/// Konfigurasi keamanan compile-time. Pin sertifikat nyata diisi lewat
/// `--dart-define=API_CERT_SHA256=...` / `AI_CERT_SHA256=...` saat rilis.
abstract final class SecurityConfig {
  static const String aiHost = 'generativelanguage.googleapis.com';

  static const String _apiPinRaw = String.fromEnvironment('API_CERT_SHA256');
  static const String _aiPinRaw = String.fromEnvironment('AI_CERT_SHA256');

  static Map<String, Set<String>> pinsForBaseUrl(String baseUrl) {
    final host = Uri.tryParse(baseUrl)?.host.toLowerCase() ?? '';
    final pins = SecurityPolicy.parsePins(_apiPinRaw);
    if (host.isEmpty || pins.isEmpty) return const {};
    return {host: pins};
  }

  static Map<String, Set<String>> get aiPins {
    final pins = SecurityPolicy.parsePins(_aiPinRaw);
    if (pins.isEmpty) return const {};
    return {aiHost: pins};
  }

  static int get configuredPinHosts {
    var count = 0;
    if (SecurityPolicy.parsePins(_apiPinRaw).isNotEmpty) count++;
    if (SecurityPolicy.parsePins(_aiPinRaw).isNotEmpty) count++;
    return count;
  }
}
