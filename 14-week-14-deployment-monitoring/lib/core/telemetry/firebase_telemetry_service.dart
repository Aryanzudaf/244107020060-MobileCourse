import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:material_ui/material_ui.dart';

import 'telemetry_service.dart';

/// Adapter Firebase untuk build yang sudah dikonfigurasi (`google-services.json`
/// / `flutterfire configure`).
///
/// - Event hanya diteruskan setelah lolos allowlist [LocalTelemetryService].
/// - Pesan error disamarkan lebih dulu; exception mentah (yang bisa memuat
///   email/token) tidak pernah dikirim ke Crashlytics.
/// - Semua data juga dicerminkan ke [LocalTelemetryService] agar halaman
///   Telemetry Lokal tetap dapat dipakai untuk verifikasi di perangkat uji.
/// - Bila Firebase belum siap, kegagalan pengiriman ditangkap dan tidak
///   mengganggu aplikasi.
class FirebaseTelemetryService implements TelemetryService {
  FirebaseTelemetryService({TelemetryService? local})
    : _local = local ?? LocalTelemetryService();

  final TelemetryService _local;

  @override
  List<TelemetryRecord> get records => _local.records;

  @override
  void logEvent(String name, {Map<String, Object?> params = const {}}) {
    if (!LocalTelemetryService.isAllowedEvent(name, params)) {
      // Delegasi ke lokal akan mencatat "drop" tanpa nilai mentah.
      _local.logEvent(name, params: params);
      return;
    }
    _local.logEvent(name, params: params);
    final safeParams = <String, Object>{};
    for (final entry in params.entries) {
      final value = entry.value;
      if (value is String || value is num || value is bool) {
        safeParams[entry.key] = value!;
      }
    }
    try {
      final analytics = FirebaseAnalytics.instance;
      unawaited(
        analytics.logEvent(name: name, parameters: safeParams).catchError((
          Object error,
        ) {
          _logSendFailure('analytics', error);
        }),
      );
    } catch (error) {
      // Getter instance dapat melempar sinkron bila Firebase belum siap.
      _logSendFailure('analytics', error);
    }
  }

  @override
  void recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
    String? context,
  }) {
    _local.recordError(error, stack, fatal: fatal, context: context);
    final summary = LocalTelemetryService.redact(error.toString());
    final safeContext = context == null
        ? null
        : LocalTelemetryService.redact(context);
    unawaited(_sendError(summary, stack, fatal: fatal, context: safeContext));
  }

  Future<void> _sendError(
    String summary,
    StackTrace stack, {
    required bool fatal,
    String? context,
  }) async {
    try {
      if (context != null) {
        await FirebaseCrashlytics.instance.setCustomKey(
          'telemetry_context',
          context,
        );
      }
      // Exception pengganti memakai pesan yang sudah disamarkan sehingga
      // Crashlytics tidak menerima objek error asli yang mungkin berisi PII.
      await FirebaseCrashlytics.instance.recordError(
        StateError(summary),
        stack,
        reason: summary,
        fatal: fatal,
      );
    } catch (error) {
      _logSendFailure('crashlytics', error);
    }
  }

  void _logSendFailure(String channel, Object error) {
    debugPrint(
      'TELEMETRY kirim $channel gagal: '
      '${LocalTelemetryService.redact(error.toString())}',
    );
  }

  @override
  void clear() => _local.clear();
}
