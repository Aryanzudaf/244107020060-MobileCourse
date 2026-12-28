import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import 'security_policy.dart';

/// Platform native (Android/iOS/desktop): pasang validasi pin SHA-256 pada
/// leaf certificate bila pin untuk host dikonfigurasi. Tanpa pin, validasi
/// TLS bawaan sistem tetap dipakai.
void installCertificatePinning(Dio dio, Map<String, Set<String>> pins) {
  if (pins.isEmpty) return;
  final adapter = dio.httpClientAdapter;
  if (adapter is! IOHttpClientAdapter) return;
  dio.httpClientAdapter = IOHttpClientAdapter(
    validateCertificate: (certificate, host, port) {
      if (certificate == null) return false;
      final hostPins = pins[host.toLowerCase()];
      if (hostPins == null || hostPins.isEmpty) return true;
      return CertificatePinningPolicy.matches(hostPins, certificate.der);
    },
  );
}
