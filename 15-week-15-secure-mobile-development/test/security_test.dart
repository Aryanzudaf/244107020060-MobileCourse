import 'dart:convert';

import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/core/format.dart';
import 'package:campus_notify/core/security/network_hardening.dart';
import 'package:campus_notify/core/security/screen_protection.dart';
import 'package:campus_notify/core/security/security_audit.dart';
import 'package:campus_notify/core/security/security_policy.dart';
import 'package:campus_notify/features/ai_chat/data/ai_chat_repository_impl.dart';
import 'package:campus_notify/features/security/presentation/pages/security_page.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _StubAdapter implements HttpClientAdapter {
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromString('ok', 200);
  }

  @override
  void close({bool force = false}) {}
}

class _GeminiStubAdapter extends _StubAdapter {
  RequestOptions? lastOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    lastOptions = options;
    return ResponseBody.fromString(
      jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': 'ok'},
              ],
            },
          },
        ],
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  group('SecurityPolicy validasi input', () {
    test('email dan password memeriksa batas aman', () {
      expect(SecurityPolicy.isValidEmail('aryan@student.polinema.ac.id'), true);
      expect(SecurityPolicy.isValidEmail('  a@b.c  '), true);
      expect(SecurityPolicy.isValidEmail('salah'), false);
      expect(SecurityPolicy.isValidEmail('a@b'), false);
      expect(SecurityPolicy.isValidEmail('a b@c.d'), false);

      expect(SecurityPolicy.isValidPassword('12345'), false);
      expect(SecurityPolicy.isValidPassword('123456'), true);
      expect(SecurityPolicy.isValidPassword('x' * 129), false);
    });

    test(
      'API key menolak whitespace, karakter kontrol, dan nilai berlebih',
      () {
        expect(SecurityPolicy.isValidApiKey('  abc-123  '), true);
        expect(SecurityPolicy.isValidApiKey('abc 123'), false);
        expect(SecurityPolicy.isValidApiKey('abc\n123'), false);
        expect(SecurityPolicy.isValidApiKey('x' * 513), false);
        expect(SecurityPolicy.isValidApiKey('   '), false);
      },
    );

    test('hanya HTTPS ke host allowlist tanpa userinfo yang diizinkan', () {
      final allowed = ['example-campus-api.test', 'AI.TEST'];
      expect(
        SecurityPolicy.isHostAllowed(
          Uri.parse('https://example-campus-api.test/v1'),
          allowed,
        ),
        true,
      );
      expect(
        SecurityPolicy.isHostAllowed(Uri.parse('https://ai.test/v1'), allowed),
        true,
      );
      expect(
        SecurityPolicy.isHostAllowed(Uri.parse('http://ai.test/v1'), allowed),
        false,
      );
      expect(
        SecurityPolicy.isHostAllowed(
          Uri.parse('https://evil.test/v1'),
          allowed,
        ),
        false,
      );
      expect(
        SecurityPolicy.isHostAllowed(
          Uri.parse('https://user:pass@ai.test/v1'),
          allowed,
        ),
        false,
      );
    });
  });

  group('Rute deep link', () {
    test(
      'rute dikenal lolos, query dibuang, traversal dan URL asing ditolak',
      () {
        expect(SecurityPolicy.safeRoute('/'), '/');
        expect(SecurityPolicy.safeRoute('pengumuman/3'), '/pengumuman/3');
        expect(
          SecurityPolicy.safeRoute('/pengumuman/3?x=1#y'),
          '/pengumuman/3',
        );
        expect(SecurityPolicy.safeRoute('/keamanan'), '/keamanan');
        expect(SecurityPolicy.safeRoute('/asisten-ai'), '/asisten-ai');
        expect(SecurityPolicy.safeRoute('/login'), '/');
        expect(SecurityPolicy.safeRoute('/pengumuman/../admin'), '/');
        expect(SecurityPolicy.safeRoute('//evil.test/pengumuman/3'), '/');
        expect(SecurityPolicy.safeRoute('https://evil.test/'), '/');
        expect(SecurityPolicy.safeRoute(''), '/');
      },
    );

    test('routeFromMessage memakai sanitasi rute', () {
      expect(routeFromMessage({'route': 'pengumuman/3'}), '/pengumuman/3');
      expect(routeFromMessage({'route': '/admin'}), '/');
      expect(routeFromMessage(const {}), '/');
    });
  });

  group('Certificate pinning', () {
    test(
      'parsePins menormalkan separator dan mengabaikan nilai tidak valid',
      () {
        const valid =
            'BA:78:16:BF:8F:01:CF:EA:41:41:40:DE:5D:AE:22:23:'
            'B0:03:61:A3:96:17:7A:9C:B4:10:FF:61:F2:00:15:AD';
        final pins = SecurityPolicy.parsePins('$valid, bukan-pin, ${'A' * 63}');
        expect(pins, {valid.replaceAll(':', '').toLowerCase()});
      },
    );

    test('fingerprint SHA-256 cocok dan berbeda ditolak', () {
      // SHA-256("abc") = ba7816bf...f20015ad
      const expected =
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
      final der = Uint8List.fromList('abc'.codeUnits);
      expect(CertificatePinningPolicy.matches({expected}, der), true);
      expect(CertificatePinningPolicy.matches({'0' * 64}, der), false);
      expect(CertificatePinningPolicy.matches({}, der), true);
    });

    test('konfigurasi pin default kosong dan host AI tetap terdefinisi', () {
      expect(SecurityConfig.aiHost, 'generativelanguage.googleapis.com');
      expect(SecurityConfig.pinsForBaseUrl('https://example.test'), isEmpty);
      expect(SecurityConfig.aiPins, isEmpty);
      expect(SecurityConfig.configuredPinHosts, 0);
    });
  });

  group('Hardening transport Dio', () {
    test('menolak HTTP sebelum menyentuh adapter', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://tes.test'));
      final adapter = _StubAdapter();
      dio.httpClientAdapter = adapter;
      hardenDio(dio, allowedHosts: ['tes.test']);

      await expectLater(dio.get('/data'), throwsA(isA<DioException>()));
      expect(adapter.calls, 0);
    });

    test('menolak host di luar allowlist dan URL berkredensial', () async {
      final adapter = _StubAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://evil.test'));
      dio.httpClientAdapter = adapter;
      hardenDio(dio, allowedHosts: ['tes.test']);

      await expectLater(dio.get('/data'), throwsA(isA<DioException>()));
      final withUserInfo = Dio(
        BaseOptions(baseUrl: 'https://user:pass@tes.test'),
      );
      withUserInfo.httpClientAdapter = adapter;
      hardenDio(withUserInfo, allowedHosts: ['tes.test']);
      await expectLater(
        withUserInfo.get('/data'),
        throwsA(isA<DioException>()),
      );
      expect(adapter.calls, 0);
    });

    test('mengizinkan HTTPS host allowlist dan mematikan redirect', () async {
      final adapter = _StubAdapter();
      final dio = Dio(
        BaseOptions(baseUrl: 'https://tes.test', followRedirects: true),
      );
      dio.httpClientAdapter = adapter;
      hardenDio(dio, allowedHosts: ['tes.test']);

      final res = await dio.get('/data');
      expect(res.statusCode, 200);
      expect(adapter.calls, 1);
      expect(dio.options.followRedirects, false);
    });
  });

  group('API key AI', () {
    test('menolak format API key yang mengandung spasi', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final repo = AiChatRepositoryImpl(dio: Dio());
      final failure = await repo.saveApiKey('abc def');
      expect(failure, isA<LocalFailure>());
      expect(failure!.message, contains('Format API key'));
    });

    test('mengirim API key lewat header, bukan query string URL', () async {
      FlutterSecureStorage.setMockInitialValues({'ai_api_key': 'test-key-123'});
      final adapter = _GeminiStubAdapter();
      final dio = Dio();
      dio.httpClientAdapter = adapter;
      final repo = AiChatRepositoryImpl(dio: dio);

      final result = await repo.askAssistant(
        systemPrompt: 'sys',
        userPrompt: 'user',
      );

      expect(result.reply, 'ok');
      expect(adapter.lastOptions!.uri.queryParameters, isEmpty);
      expect(adapter.lastOptions!.headers['x-goog-api-key'], 'test-key-123');
      expect(adapter.lastOptions!.uri.toString(), isNot(contains('key=')));
    });
  });

  group('Audit keamanan', () {
    test('web melaporkan penyimpanan dan layar sebagai terbatas', () {
      final checks = buildSecurityAudit(
        isWeb: true,
        screenProtectionActive: false,
        configuredPinHosts: 0,
      );
      final byId = {for (final c in checks) c.id: c};
      expect(byId['storage']!.status, SecurityStatus.terbatas);
      expect(byId['screen']!.status, SecurityStatus.terbatas);
      expect(byId['pinning']!.status, SecurityStatus.terbatas);
      expect(byId['transport']!.status, SecurityStatus.aktif);
      expect(byId['manifest']!.status, SecurityStatus.aktif);
    });

    test('native dengan proteksi layar dan pin aktif semuanya aktif', () {
      final checks = buildSecurityAudit(
        isWeb: false,
        screenProtectionActive: true,
        configuredPinHosts: 2,
      );
      expect(checks.every((c) => c.status == SecurityStatus.aktif), true);
      expect(
        checks.firstWhere((c) => c.id == 'pinning').detail,
        contains('2 host'),
      );
    });

    test('native tanpa proteksi layar melaporkan belum aktif', () {
      final checks = buildSecurityAudit(
        isWeb: false,
        screenProtectionActive: false,
        configuredPinHosts: 0,
      );
      final byId = {for (final c in checks) c.id: c};
      expect(byId['screen']!.status, SecurityStatus.belum);
      expect(byId['screen']!.statusLabel, 'Belum');
    });

    test('ScreenProtection aman tanpa plugin (test/VM)', () async {
      final enabled = await ScreenProtection.enable();
      expect(enabled, false);
      expect(ScreenProtection.enabled, false);
    });
  });

  testWidgets('SecurityPage menampilkan seluruh kontrol dan bisa dicek ulang', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const channel = MethodChannel('campus_notify/security');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'enableSecureScreen');
          return true;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      ScreenProtection.resetForTest();
    });
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: SecurityPage())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pusat Keamanan'), findsOneWidget);
    expect(find.text('Postur keamanan'), findsOneWidget);
    for (final title in [
      'Penyimpanan token & API key',
      'Enkripsi transport',
      'Certificate pinning',
      'Proteksi layar (FLAG_SECURE)',
      'Hardening manifest Android',
      'Privasi log & validasi input',
    ]) {
      expect(find.text(title), findsOneWidget);
    }

    await tester.ensureVisible(find.text('Jalankan ulang pemeriksaan'));
    await tester.tap(find.text('Jalankan ulang pemeriksaan'));
    await tester.pumpAndSettle();
    expect(find.text('Jalankan ulang pemeriksaan'), findsOneWidget);
    expect(ScreenProtection.enabled, true);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('security-check-screen')),
        matching: find.text('Aktif'),
      ),
      findsOneWidget,
    );
  });
}
