import 'dart:ui';

import 'package:campus_notify/core/telemetry/firebase_telemetry_service.dart';
import 'package:campus_notify/core/telemetry/telemetry_error_handlers.dart';
import 'package:campus_notify/core/telemetry/telemetry_providers.dart';
import 'package:campus_notify/core/telemetry/telemetry_service.dart';
import 'package:campus_notify/features/auth/data/session_store_impl.dart';
import 'package:campus_notify/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_notify/features/telemetry/presentation/pages/telemetry_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('LocalTelemetryService', () {
    test('menerima event allowlist dan menolak event/parameter asing', () {
      final service = LocalTelemetryService();

      service.logEvent('screen_view', params: {'screen_name': 'home'});
      service.logEvent('auth_login', params: {'result': 'success'});
      service.logEvent('beta_feedback_sent', params: {'screen_name': 'home'});
      service.logEvent('auth_login', params: {'result': 'unknown'});
      service.logEvent('screen_view', params: {'screen_name': 'login'});
      service.logEvent(
        'screen_view',
        params: {'screen_name': 'home', 'email': 'a@b.c'},
      );
      service.logEvent('beta_feedback_sent', params: {'screen_name': 'login'});
      service.logEvent('event_asing', params: {});

      final events = service.records.whereType<TelemetryEvent>().toList();
      expect(events, hasLength(4));
      expect(events.map((e) => e.name), [
        'screen_view',
        'auth_login',
        'beta_feedback_sent',
        'screen_view',
      ]);
    });

    test('menyamarkan email, NIK, HP, URL, token, dan key=value', () {
      const raw =
          'Gagal: email a@b.c, NIK 3507123456789012, '
          'HP +6281234567890, URL https://private.test/?key=abc, '
          'Authorization: Bearer abc.def.ghi, password=rahasia123, '
          'nilai panjang 1234567890abcdefghijklmnop';

      final redacted = LocalTelemetryService.redact(raw);

      expect(redacted, isNot(contains('a@b.c')));
      expect(redacted, isNot(contains('3507123456789012')));
      expect(redacted, isNot(contains('+6281234567890')));
      expect(redacted, isNot(contains('private.test')));
      expect(redacted, isNot(contains('abc.def.ghi')));
      expect(redacted, isNot(contains('rahasia123')));
      expect(redacted, isNot(contains('1234567890abcdefghijklmnop')));
      expect(redacted, contains('[email]'));
      expect(redacted, contains('[nik]'));
      expect(redacted, contains('[phone]'));
      expect(redacted, contains('[url]'));
      expect(redacted, contains('[token]'));
      expect(redacted, contains('password=[redacted]'));
    });

    test('recordError menyamarkan ringkasan dan mempertahankan fatal', () {
      final service = LocalTelemetryService();

      service.recordError(
        StateError('email a@b.c token=rahasia'),
        StackTrace.current,
        fatal: true,
        context: 'uji a@b.c',
      );

      final error = service.records.single as TelemetryError;
      expect(error.fatal, isTrue);
      expect(error.summary, isNot(contains('a@b.c')));
      expect(error.summary, isNot(contains('rahasia')));
      expect(error.context, 'uji [email]');
    });

    test('membatasi jumlah record di memori', () {
      final service = LocalTelemetryService();

      for (var i = 0; i < LocalTelemetryService.maxRecords + 5; i++) {
        service.logEvent('auth_login', params: {'result': 'success'});
      }

      expect(service.records, hasLength(LocalTelemetryService.maxRecords));
      service.clear();
      expect(service.records, isEmpty);
    });
  });

  test(
    'handler error global mencatat fatal dan meneruskan ke handler lama',
    () {
      final service = LocalTelemetryService();
      final previousFlutter = FlutterError.onError;
      final previousPlatform = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = previousFlutter;
        PlatformDispatcher.instance.onError = previousPlatform;
      });
      var presented = false;
      FlutterError.onError = (_) => presented = true;

      installGlobalErrorHandlers(service);

      FlutterError.reportError(
        FlutterErrorDetails(
          exception: StateError('email a@b.c'),
          stack: StackTrace.current,
        ),
      );
      final handled = PlatformDispatcher.instance.onError!(
        StateError('token=rahasia'),
        StackTrace.current,
      );

      expect(presented, isTrue);
      expect(handled, isTrue);
      final errors = service.records.whereType<TelemetryError>().toList();
      expect(errors, hasLength(2));
      expect(errors.map((e) => e.fatal), [true, true]);
      expect(errors.map((e) => e.context), [
        'flutter_framework',
        'platform_dispatcher',
      ]);
      expect(errors.map((e) => e.summary).join(), isNot(contains('a@b.c')));
      expect(errors.map((e) => e.summary).join(), isNot(contains('rahasia')));
    },
  );

  test('login sukses dan gagal mencatat auth_login', () async {
    final telemetry = LocalTelemetryService();
    final store = MemorySessionStore();
    final container = ProviderContainer(
      overrides: [
        telemetryServiceProvider.overrideWithValue(telemetry),
        sessionStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(authStateProvider.notifier);
    await notifier.login('aryan@student.polinema.ac.id', 'rahasia123');
    await notifier.login('salah', '123');

    final events = telemetry.records.whereType<TelemetryEvent>().toList();
    expect(events.map((e) => e.params['result']), ['success', 'failure']);
  });

  test('FirebaseTelemetryService mencerminkan data ke penyimpanan lokal', () {
    final local = LocalTelemetryService();
    final service = FirebaseTelemetryService(local: local);

    expect(
      () => service.logEvent('screen_view', params: {'screen_name': 'home'}),
      returnsNormally,
    );
    expect(
      () => service.recordError(
        StateError('email a@b.c'),
        StackTrace.current,
        fatal: false,
      ),
      returnsNormally,
    );

    expect(local.records, hasLength(2));
    expect(
      local.records.whereType<TelemetryError>().single.summary,
      isNot(contains('a@b.c')),
    );
  });

  testWidgets(
    'TelemetryPage menampilkan event, error tersamarkan, dan dialog',
    (tester) async {
      final service = LocalTelemetryService();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [telemetryServiceProvider.overrideWithValue(service)],
          child: const MaterialApp(home: TelemetryPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Telemetry Lokal'), findsOneWidget);
      expect(find.text('Event (1)'), findsOneWidget);
      expect(find.text('screen_view'), findsOneWidget);

      await tester.tap(find.text('Simulasikan error non-fatal'));
      await tester.pumpAndSettle();
      expect(find.text('Error (1)'), findsOneWidget);
      expect(find.textContaining('[email]'), findsOneWidget);
      expect(find.textContaining('rahasia123'), findsNothing);
      expect(find.textContaining('private.test'), findsNothing);

      await tester.tap(find.text('Kirim umpan balik beta'));
      await tester.pumpAndSettle();
      expect(find.text('Umpan balik beta'), findsOneWidget);
      await tester.tap(find.text('Asisten AI'));
      await tester.pumpAndSettle();

      final feedback = service.records
          .whereType<TelemetryEvent>()
          .where((e) => e.name == 'beta_feedback_sent')
          .single;
      expect(feedback.params, {'screen_name': 'ai_chat'});
      expect(find.text('Event (2)'), findsOneWidget);
    },
  );
}
