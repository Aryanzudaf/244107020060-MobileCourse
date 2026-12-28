import 'dart:convert';

import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/ai_chat/data/ai_chat_repository_impl.dart';
import 'package:campus_notify/features/ai_chat/domain/repositories/ai_chat_repository.dart';
import 'package:campus_notify/features/ai_chat/domain/usecases/ask_campus_assistant.dart';
import 'package:campus_notify/features/auth/domain/entities/auth_session.dart';
import 'package:campus_notify/features/auth/domain/repositories/auth_repository.dart';
import 'package:campus_notify/features/auth/domain/usecases/login.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

/// Adapter Dio stub: tidak ada HTTP sungguhan, semua respons dikendalikan test.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

  final ResponseBody Function(RequestOptions options) _handler;
  int calls = 0;
  RequestOptions? lastOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    lastOptions = options;
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _geminiSuccess(String text) => ResponseBody.fromString(
  jsonEncode({
    'candidates': [
      {
        'content': {
          'parts': [
            {'text': text},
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

class _RecordingAuthRepository implements AuthRepository {
  String? lastEmail;
  String? lastPassword;
  var calls = 0;

  @override
  Future<({AuthSession? session, Failure? failure})> login({
    required String email,
    required String password,
  }) async {
    calls++;
    lastEmail = email;
    lastPassword = password;
    return (
      session: const AuthSession(access: 'a', refresh: 'r'),
      failure: null,
    );
  }

  @override
  Future<({String? access, Failure? failure})> refresh(
    String refreshToken,
  ) async => (access: 'a', failure: null);
}

class _SpyAiChatRepository implements AiChatRepository {
  String? lastSystemPrompt;
  String? lastUserPrompt;

  @override
  Future<({String? reply, Failure? failure})> askAssistant({
    required String systemPrompt,
    required String userPrompt,
  }) async {
    lastSystemPrompt = systemPrompt;
    lastUserPrompt = userPrompt;
    return (reply: 'ok', failure: null);
  }

  @override
  Future<({bool hasKey, Failure? failure})> hasApiKey() async =>
      (hasKey: true, failure: null);

  @override
  Future<Failure?> saveApiKey(String apiKey) async => null;
}

AiChatRepositoryImpl _repoWithKey(_StubAdapter adapter) {
  FlutterSecureStorage.setMockInitialValues({'ai_api_key': 'test-secret-key'});
  final dio = Dio(BaseOptions(baseUrl: 'https://ai.test'));
  dio.httpClientAdapter = adapter;
  return AiChatRepositoryImpl(dio: dio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Login (unit, kasus tepi)', () {
    test('menolak email kosong dan password kosong', () async {
      final repo = _RecordingAuthRepository();
      final result = await Login(repo).call(email: '   ', password: '');
      expect(result.session, isNull);
      expect(result.failure, isA<AuthFailure>());
      expect(repo.calls, 0);
    });

    test('batas panjang password: 5 ditolak, 6 diterima', () async {
      final repo = _RecordingAuthRepository();
      final tooShort = await Login(repo)
          .call(email: 'a@b.c', password: '12345');
      expect(tooShort.failure, isA<AuthFailure>());
      expect(repo.calls, 0);

      final ok = await Login(repo).call(email: 'a@b.c', password: '123456');
      expect(ok.failure, isNull);
      expect(repo.calls, 1);
      expect(repo.lastPassword, '123456');
    });
  });

  group('AskCampusAssistant (unit, kasus tepi)', () {
    test('memotong pertanyaan yang melebihi 300 karakter', () async {
      final repo = _SpyAiChatRepository();
      final assistant = AskCampusAssistant(repo);
      final longQuestion = '${'x' * AskCampusAssistant.maxPromptLength}TAIL';

      final result = await assistant.call(
        question: longQuestion,
        announcements: const [],
      );

      expect(result.isFallback, isFalse);
      expect(repo.lastUserPrompt, isNot(contains('TAIL')));
      expect(repo.lastUserPrompt, contains('x' * 300));
    });

    test('menyensor nomor HP format +62 dan NIK 16 digit', () async {
      final repo = _SpyAiChatRepository();
      final assistant = AskCampusAssistant(repo);

      await assistant.call(
        question: 'Hubungi +6281234567890, NIK 3507123456789012',
        announcements: const [],
      );

      expect(repo.lastUserPrompt, isNot(contains('+6281234567890')));
      expect(repo.lastUserPrompt, isNot(contains('3507123456789012')));
      expect(repo.lastUserPrompt, contains('[NO-HP-DISENSOR]'));
      expect(repo.lastUserPrompt, contains('[NIK-DISENSOR]'));
    });

    test('fallback umum saat daftar pengumuman kosong', () async {
      final repo = _SpyAiChatRepository();
      final assistant = AskCampusAssistant(repo);
      final result = await assistant.call(
        question: 'Kapan UTS?',
        announcements: const [],
      );

      // Spy mengembalikan reply sukses; ini memastikan konteks kosong tidak
      // membuat use case melempar.
      expect(result.isFallback, isFalse);
      expect(repo.lastUserPrompt, contains('(belum ada pengumuman)'));
    });
  });

  group('AiChatRepositoryImpl (fake Dio + secure storage palsu)', () {
    test('menyimpan API key ter-trim dan melaporkan hasApiKey', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final dio = Dio(BaseOptions(baseUrl: 'https://ai.test'));
      final repo = AiChatRepositoryImpl(dio: dio);

      expect((await repo.hasApiKey()).hasKey, isFalse);
      expect((await repo.saveApiKey('   '))?.message, contains('kosong'));
      expect(await repo.saveApiKey('  abc-123  '), isNull);
      expect((await repo.hasApiKey()).hasKey, isTrue);
      expect(
        await const FlutterSecureStorage().read(key: 'ai_api_key'),
        'abc-123',
      );
    });

    test('sukses mem-parse jawaban dan cache mencegah request kedua', () async {
      final adapter = _StubAdapter((_) => _geminiSuccess('Jawaban AI'));
      final repo = _repoWithKey(adapter);

      final first = await repo.askAssistant(
        systemPrompt: 'sys',
        userPrompt: 'user',
      );
      final second = await repo.askAssistant(
        systemPrompt: 'sys',
        userPrompt: 'user',
      );

      expect(first.failure, isNull);
      expect(first.reply, 'Jawaban AI');
      expect(second.reply, 'Jawaban AI');
      expect(adapter.calls, 1);
    });

    test('respons dengan parts kosong menjadi failure', () async {
      final adapter = _StubAdapter(
        (_) => ResponseBody.fromString(
          jsonEncode({
            'candidates': [
              {
                'content': {'parts': []},
              },
            ],
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );
      final repo = _repoWithKey(adapter);

      final result = await repo.askAssistant(
        systemPrompt: 'sys',
        userPrompt: 'user',
      );

      expect(result.reply, isNull);
      expect(result.failure, isA<NetworkFailure>());
    });

    test('memetakan 429 dan 403 ke pesan ramah', () async {
      final busy = _repoWithKey(
        _StubAdapter(
          (_) => ResponseBody.fromString(
            '{"error":"rate"}',
            429,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          ),
        ),
      );
      final busyResult = await busy.askAssistant(
        systemPrompt: 'sys',
        userPrompt: 'rate',
      );
      expect(busyResult.failure, isA<NetworkFailure>());
      expect(busyResult.failure!.message, contains('rate limit'));

      final forbidden = _repoWithKey(
        _StubAdapter(
          (_) => ResponseBody.fromString(
            '{"error":"key"}',
            403,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          ),
        ),
      );
      final forbiddenResult = await forbidden.askAssistant(
        systemPrompt: 'sys',
        userPrompt: 'forbidden',
      );
      expect(forbiddenResult.failure, isA<AuthFailure>());
      expect(forbiddenResult.failure!.message, contains('tidak valid'));
    });

    test('kuota 20 request per sesi membatasi request ke-21', () async {
      final adapter = _StubAdapter((_) => _geminiSuccess('ok'));
      final repo = _repoWithKey(adapter);

      for (var i = 0; i < AiChatRepositoryImpl.maxRequestsPerSession; i++) {
        final res = await repo.askAssistant(
          systemPrompt: 'sys',
          userPrompt: 'q$i',
        );
        expect(res.failure, isNull, reason: 'request ke-${i + 1}');
      }

      final over = await repo.askAssistant(
        systemPrompt: 'sys',
        userPrompt: 'q-over',
      );

      expect(over.reply, isNull);
      expect(over.failure, isA<NetworkFailure>());
      expect(over.failure!.message, contains('20 request'));
      expect(adapter.calls, AiChatRepositoryImpl.maxRequestsPerSession);
    });

    test(
      'tanpa API key mengembalikan AuthFailure tanpa memanggil Dio',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        final adapter = _StubAdapter((_) => _geminiSuccess('tidak dipakai'));
        final dio = Dio(BaseOptions(baseUrl: 'https://ai.test'));
        dio.httpClientAdapter = adapter;
        final repo = AiChatRepositoryImpl(dio: dio);

        final result = await repo.askAssistant(
          systemPrompt: 'sys',
          userPrompt: 'user',
        );

        expect(result.reply, isNull);
        expect(result.failure, isA<AuthFailure>());
        expect(adapter.calls, 0);
      },
    );
  });
}
