import 'package:material_ui/material_ui.dart';

/// Kontrak telemetry minimal. Implementasi produksi dapat meneruskan ke
/// Crashlytics/Analytics; implementasi lokal menyimpan data di memori untuk
/// demo/test tanpa mengirim apa pun ke jaringan.
abstract interface class TelemetryService {
  List<TelemetryRecord> get records;

  void logEvent(String name, {Map<String, Object?> params = const {}});

  void recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
    String? context,
  });

  void clear();
}

sealed class TelemetryRecord {
  const TelemetryRecord(this.recordedAt);

  final DateTime recordedAt;
}

final class TelemetryEvent extends TelemetryRecord {
  TelemetryEvent({
    required this.name,
    required this.params,
    DateTime? recordedAt,
  }) : super(recordedAt ?? DateTime.now());

  final String name;
  final Map<String, Object?> params;
}

final class TelemetryError extends TelemetryRecord {
  TelemetryError({
    required this.summary,
    required this.fatal,
    this.context,
    DateTime? recordedAt,
  }) : super(recordedAt ?? DateTime.now());

  final String summary;
  final bool fatal;
  final String? context;
}

/// Implementasi lokal untuk demo dan test.
///
/// Hanya event/parameter yang masuk allowlist yang dicatat. Pesan error
/// disamarkan sebelum disimpan atau dicetak, sehingga email, token, nomor HP,
/// NIK, dan URL privat tidak masuk log.
///
/// Taksonomi event (lihat `14-week-14-deployment-monitoring/docs/telemetry-plan.md`):
/// - `screen_view`: `{screen_name: login|home|announcement_list|ai_chat|telemetry}`
/// - `auth_login`: `{result: success|failure}`
/// - `beta_feedback_sent`: `{screen_name: home|announcement_list|ai_chat}`
class LocalTelemetryService implements TelemetryService {
  static const maxRecords = 100;

  static const _allowedEvents = <String, Set<String>>{
    'screen_view': {'screen_name'},
    'auth_login': {'result'},
    'beta_feedback_sent': {'screen_name'},
  };

  static const _allowedScreenNames = {
    'login',
    'home',
    'announcement_list',
    'announcement_detail',
    'ai_chat',
    'telemetry',
    'security',
  };

  static const _allowedLoginResults = {'success', 'failure'};

  static const _allowedFeedbackScreens = {
    'home',
    'announcement_list',
    'ai_chat',
  };

  final _records = <TelemetryRecord>[];

  @override
  List<TelemetryRecord> get records => List.unmodifiable(_records);

  @override
  void logEvent(String name, {Map<String, Object?> params = const {}}) {
    if (!isAllowedEvent(name, params)) {
      // Jangan pernah mencetak nilai mentah dari event yang ditolak.
      debugPrint('TELEMETRY drop event tidak diizinkan: $name');
      return;
    }
    _records.add(TelemetryEvent(name: name, params: Map.unmodifiable(params)));
    _trim();
    debugPrint('TELEMETRY event=$name params=$params');
  }

  @override
  void recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
    String? context,
  }) {
    final summary = redact(error.toString());
    final safeContext = context == null ? null : redact(context);
    _records.add(
      TelemetryError(summary: summary, fatal: fatal, context: safeContext),
    );
    _trim();
    debugPrint(
      'TELEMETRY error fatal=$fatal context=${safeContext ?? '-'} '
      'summary=$summary',
    );
  }

  @override
  void clear() => _records.clear();

  void _trim() {
    while (_records.length > maxRecords) {
      _records.removeAt(0);
    }
  }

  /// Allowlist dipakai bersama oleh penyimpanan lokal dan adapter Firebase.
  static bool isAllowedEvent(String name, Map<String, Object?> params) {
    final allowedParams = _allowedEvents[name];
    if (allowedParams == null) return false;
    if (!allowedParams.containsAll(params.keys)) return false;
    if (params.length != allowedParams.length) return false;

    return switch (name) {
      'screen_view' => _allowedScreenNames.contains(params['screen_name']),
      'auth_login' => _allowedLoginResults.contains(params['result']),
      'beta_feedback_sent' => _allowedFeedbackScreens.contains(
        params['screen_name'],
      ),
      _ => false,
    };
  }

  /// Menyamarkan data sensitif dari pesan error sebelum masuk log/record.
  static String redact(String input) {
    var value = input;

    value = value.replaceAll(RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+'), '[email]');
    value = value.replaceAll(RegExp(r'\b\d{16}\b'), '[nik]');
    value = value.replaceAll(RegExp(r'\+?62\d{8,13}\b'), '[phone]');
    value = value.replaceAll(RegExp(r'\b0\d{9,13}\b'), '[phone]');
    value = value.replaceAll(
      RegExp(r'https?://\S+', caseSensitive: false),
      '[url]',
    );
    value = value.replaceAll(
      RegExp(r'\bBearer\s+[A-Za-z0-9._~+/=-]+', caseSensitive: false),
      'Bearer [token]',
    );
    value = value.replaceAllMapped(
      RegExp(
        r'(key|token|password|secret)\s*[=:]\s*[^\s,;]+',
        caseSensitive: false,
      ),
      (match) => '${match.group(1)}=[redacted]',
    );
    value = value.replaceAll(RegExp(r'\b[A-Za-z0-9_-]{24,}\b'), '[token]');

    if (value.length > 200) {
      value = '${value.substring(0, 200)}...';
    }
    return value;
  }
}
