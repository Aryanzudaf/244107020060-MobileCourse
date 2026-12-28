/// Fungsi murni tanpa Flutter/Dio: aman diuji tanpa widget dan bebas
/// dipakai data layer maupun presentation.
library;

import 'security/security_policy.dart';

/// Data payload push -> rute deep link. Selalu kembalikan path ber-slash dan
/// hanya rute yang dikenal aplikasi; rute asing jatuh aman ke `/`.
String routeFromMessage(Map<String, dynamic> data) {
  final route = data['route']?.toString() ?? '/';
  return SecurityPolicy.safeRoute(route);
}

/// Token penuh tidak pernah tampil di UI/log: 12 karakter pertama + `...`.
String tokenPreview(String? token) {
  if (token == null || token.isEmpty) return '-';
  final head = token.length <= 12 ? token : token.substring(0, 12);
  return '$head...';
}
