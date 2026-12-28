import 'package:dio/dio.dart';

import 'network_hardening_stub.dart'
    if (dart.library.io) 'network_hardening_io.dart'
    as platform;
import 'security_policy.dart';

/// Interceptor yang menolak permintaan sebelum menyentuh jaringan bila
/// skema bukan HTTPS, host di luar allowlist, atau URL membawa kredensial.
class SecurityInterceptor extends Interceptor {
  SecurityInterceptor({required Iterable<String> allowedHosts})
    : _allowedHosts = allowedHosts
          .map((host) => host.toLowerCase())
          .where((host) => host.isNotEmpty)
          .toSet();

  final Set<String> _allowedHosts;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final uri = options.uri;
    if (uri.scheme.toLowerCase() != 'https') {
      handler.reject(_blocked(options, 'HTTPS wajib digunakan.'));
      return;
    }
    if (uri.userInfo.isNotEmpty) {
      handler.reject(_blocked(options, 'Kredensial di URL tidak diizinkan.'));
      return;
    }
    if (!_allowedHosts.contains(uri.host.toLowerCase())) {
      handler.reject(_blocked(options, 'Host tidak ada di allowlist.'));
      return;
    }
    handler.next(options);
  }

  DioException _blocked(RequestOptions options, String reason) {
    return DioException(
      requestOptions: options,
      type: DioExceptionType.unknown,
      error: 'Diblokir kebijakan keamanan: $reason',
      message: 'Diblokir kebijakan keamanan: $reason',
    );
  }
}

/// Memasang kebijakan transport pada Dio: redirect dimatikan, setiap request
/// divalidasi interceptor, dan pinning sertifikat dipasang di platform native.
void hardenDio(
  Dio dio, {
  required Iterable<String> allowedHosts,
  Map<String, Set<String>> certificatePins = const {},
}) {
  dio.options.followRedirects = false;
  dio.interceptors.add(SecurityInterceptor(allowedHosts: allowedHosts));
  platform.installCertificatePinning(dio, certificatePins);
}

/// Validasi host tanpa membawa Dio, dipakai ulang oleh test/UI.
bool isRequestAllowed(Uri uri, Iterable<String> allowedHosts) =>
    SecurityPolicy.isHostAllowed(uri, allowedHosts);
