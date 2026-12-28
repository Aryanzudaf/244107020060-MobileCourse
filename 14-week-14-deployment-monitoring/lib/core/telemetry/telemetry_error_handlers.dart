import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'telemetry_service.dart';

/// Memasang handler error global. Di produksi, implementasi telemetry dapat
/// meneruskan ke Crashlytics; di demo lokal, error hanya disimpan/disamarkan.
void installGlobalErrorHandlers(TelemetryService telemetry) {
  final previousOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    telemetry.recordError(
      details.exception,
      details.stack ?? StackTrace.current,
      fatal: true,
      context: 'flutter_framework',
    );
    if (previousOnError != null) {
      previousOnError(details);
    } else {
      FlutterError.presentError(details);
    }
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    telemetry.recordError(
      error,
      stack,
      fatal: true,
      context: 'platform_dispatcher',
    );
    return true;
  };
}
