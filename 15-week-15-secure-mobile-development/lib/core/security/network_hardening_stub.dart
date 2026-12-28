import 'package:dio/dio.dart';

/// Web tidak memakai adapter dart:io; TLS dan pinning ditangani browser.
void installCertificatePinning(Dio dio, Map<String, Set<String>> pins) {}
