import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'telemetry_service.dart';

/// Default lokal agar aplikasi/test tidak pernah mengirim data tanpa
/// konfigurasi eksplisit. Produksi dapat mengganti dengan implementasi
/// Crashlytics/Analytics saat Firebase tersedia.
final telemetryServiceProvider = Provider<TelemetryService>(
  (ref) => LocalTelemetryService(),
);
