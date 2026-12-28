import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/ai_chat/domain/repositories/ai_chat_repository.dart';
import 'package:campus_notify/features/ai_chat/domain/usecases/ask_campus_assistant.dart';
import 'package:flutter_test/flutter_test.dart';

class _SpyAiChatRepository implements AiChatRepository {
  _SpyAiChatRepository({this.reply, this.failure});

  final String? reply;
  final Failure? failure;
  String? lastSystemPrompt;
  String? lastUserPrompt;

  @override
  Future<({String? reply, Failure? failure})> askAssistant({
    required String systemPrompt,
    required String userPrompt,
  }) async {
    lastSystemPrompt = systemPrompt;
    lastUserPrompt = userPrompt;
    return (reply: reply, failure: failure);
  }

  @override
  Future<({bool hasKey, Failure? failure})> hasApiKey() async =>
      (hasKey: true, failure: null);

  @override
  Future<Failure?> saveApiKey(String apiKey) async => null;
}

void main() {
  const sampleAnnouncements = [
    (
      title: 'UTS Pemrograman Mobile',
      body: 'UTS berlangsung 24 November 2026 di Laboratorium 3.',
    ),
    (
      title: 'Jadwal kuliah berubah',
      body: 'Kelas TI-3D pindah ke Ruang A2 jam 13.00.',
    ),
  ];

  test('menolak pertanyaan kosong atau hanya spasi', () async {
    final repo = _SpyAiChatRepository(reply: 'ok');
    final useCase = AskCampusAssistant(repo);

    final result = await useCase.call(
      question: '   ',
      announcements: sampleAnnouncements,
    );

    expect(result.isFallback, isTrue);
    expect(result.failure, isA<LocalFailure>());
    expect(repo.lastUserPrompt, isNull);
  });

  test('menyensor NIK dan nomor HP sebelum dikirim ke AI API', () async {
    final repo = _SpyAiChatRepository(reply: 'Silakan cek jadwal.');
    final useCase = AskCampusAssistant(repo);

    final result = await useCase.call(
      question: 'NIK saya 3507123456789012 dan HP 081234567890, kapan UTS?',
      announcements: sampleAnnouncements,
    );

    expect(result.isFallback, isFalse);
    expect(repo.lastUserPrompt, isNotNull);
    expect(repo.lastUserPrompt, isNot(contains('3507123456789012')));
    expect(repo.lastUserPrompt, isNot(contains('081234567890')));
    expect(repo.lastUserPrompt, contains('[NIK-DISENSOR]'));
    expect(repo.lastUserPrompt, contains('[NO-HP-DISENSOR]'));
  });

  test('mengembalikan respons AI saat API sukses', () async {
    final repo = _SpyAiChatRepository(
      reply: 'UTS diadakan 24 November 2026 di Lab 3.',
    );
    final useCase = AskCampusAssistant(repo);

    final result = await useCase.call(
      question: 'Kapan UTS?',
      announcements: sampleAnnouncements,
    );

    expect(result.isFallback, isFalse);
    expect(result.failure, isNull);
    expect(result.reply, contains('24 November 2026'));
  });

  test('memakai fallback pengumuman lokal saat AI API gagal', () async {
    final repo = _SpyAiChatRepository(
      failure: const NetworkFailure('Koneksi terputus'),
    );
    final useCase = AskCampusAssistant(repo);

    final result = await useCase.call(
      question: 'Kapan jadwal UTS dilaksanakan?',
      announcements: sampleAnnouncements,
    );

    expect(result.isFallback, isTrue);
    expect(result.failure, isA<NetworkFailure>());
    expect(result.reply, contains('Mode offline aktif'));
    expect(result.reply, contains('UTS Pemrograman Mobile'));
  });

  test('memakai fallback umum bila tidak ada kata kunci cocok', () async {
    final repo = _SpyAiChatRepository(
      failure: const AuthFailure('API key belum diatur'),
    );
    final useCase = AskCampusAssistant(repo);

    final result = await useCase.call(
      question: 'Dimana kantin terdekat?',
      announcements: sampleAnnouncements,
    );

    expect(result.isFallback, isTrue);
    expect(result.reply, contains('Cari pengumuman'));
  });
}
