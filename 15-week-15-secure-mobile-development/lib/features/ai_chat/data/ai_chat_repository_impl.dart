import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/failures.dart';
import '../../../core/security/network_hardening.dart';
import '../../../core/security/security_policy.dart';
import '../domain/repositories/ai_chat_repository.dart';

/// Implementasi data untuk AI Chat menggunakan Gemini REST API (via Dio),
/// penyimpanan API key terenkripsi (`FlutterSecureStorage`), cache lokal,
/// dan pembatasan kuota request per sesi.
class AiChatRepositoryImpl implements AiChatRepository {
  AiChatRepositoryImpl({Dio? dio, FlutterSecureStorage? storage})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 20),
            ),
          ),
      _storage = storage ?? const FlutterSecureStorage() {
    hardenDio(
      _dio,
      allowedHosts: [SecurityConfig.aiHost],
      certificatePins: SecurityConfig.aiPins,
    );
  }

  final Dio _dio;
  final FlutterSecureStorage _storage;
  final Map<String, String> _cache = {};
  int _requestCount = 0;

  static const _apiKeyStorageKey = 'ai_api_key';
  static const int maxRequestsPerSession = 20;
  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';

  @override
  Future<({bool hasKey, Failure? failure})> hasApiKey() async {
    try {
      final key = await _storage.read(key: _apiKeyStorageKey);
      return (hasKey: key != null && key.trim().isNotEmpty, failure: null);
    } catch (_) {
      return (
        hasKey: false,
        failure: const LocalFailure(
          'Gagal membaca API key dari secure storage.',
        ),
      );
    }
  }

  @override
  Future<Failure?> saveApiKey(String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      return const LocalFailure('API key tidak boleh kosong.');
    }
    if (!SecurityPolicy.isValidApiKey(trimmed)) {
      return const LocalFailure('Format API key tidak valid.');
    }
    try {
      await _storage.write(key: _apiKeyStorageKey, value: trimmed);
      return null;
    } catch (_) {
      return const LocalFailure('Gagal menyimpan API key ke secure storage.');
    }
  }

  @override
  Future<({String? reply, Failure? failure})> askAssistant({
    required String systemPrompt,
    required String userPrompt,
  }) async {
    final cacheKey = '$systemPrompt::$userPrompt';
    final cached = _cache[cacheKey];
    if (cached != null) {
      return (reply: cached, failure: null);
    }

    if (_requestCount >= maxRequestsPerSession) {
      return (
        reply: null,
        failure: const NetworkFailure(
          'Batas penggunaan AI sesi ini (20 request) telah tercapai.',
        ),
      );
    }

    final keyResult = await hasApiKey();
    if (keyResult.failure != null) {
      return (reply: null, failure: keyResult.failure);
    }
    if (!keyResult.hasKey) {
      return (
        reply: null,
        failure: const AuthFailure(
          'API key AI belum diatur. Silakan atur di menu Pengaturan.',
        ),
      );
    }

    try {
      final apiKey = await _storage.read(key: _apiKeyStorageKey);
      _requestCount++;

      final response = await _dio.post<Map<String, dynamic>>(
        _endpoint,
        // API key dikirim lewat header, bukan query string, agar tidak
        // tercatat di URL/log proxy.
        options: Options(headers: {'x-goog-api-key': apiKey}),
        data: {
          'systemInstruction': {
            'parts': [
              {'text': systemPrompt},
            ],
          },
          'contents': [
            {
              'parts': [
                {'text': userPrompt},
              ],
            },
          ],
        },
      );

      final text = _extractGeminiText(response.data);
      if (text == null || text.isEmpty) {
        return (
          reply: null,
          failure: const NetworkFailure('Respons AI kosong atau tidak valid.'),
        );
      }
      _cache[cacheKey] = text;
      return (reply: text, failure: null);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 429) {
        return (
          reply: null,
          failure: const NetworkFailure(
            'Layanan AI sedang sibuk (rate limit).',
          ),
        );
      }
      if (status == 401 || status == 403) {
        return (
          reply: null,
          failure: const AuthFailure(
            'API key AI tidak valid atau kedaluwarsa.',
          ),
        );
      }
      return (
        reply: null,
        failure: const NetworkFailure(
          'Tidak dapat terhubung ke layanan AI. Periksa koneksi internet.',
        ),
      );
    } catch (_) {
      return (
        reply: null,
        failure: const NetworkFailure(
          'Terjadi kesalahan saat memanggil AI API.',
        ),
      );
    }
  }

  String? _extractGeminiText(Map<String, dynamic>? data) {
    final candidates = data?['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;
    final first = candidates.first;
    if (first is! Map<String, dynamic>) return null;
    final content = first['content'];
    if (content is! Map<String, dynamic>) return null;
    final parts = content['parts'];
    if (parts is! List || parts.isEmpty) return null;
    final part = parts.first;
    if (part is! Map<String, dynamic>) return null;
    final text = part['text'];
    return text is String ? text.trim() : null;
  }
}

/// Implementasi demo/test deterministik tanpa memanggil API eksternal atau
/// menyimpan secret di kode sumber.
class FakeAiChatRepository implements AiChatRepository {
  FakeAiChatRepository({this.simulateError = false, bool initialHasKey = true})
    : _hasKey = initialHasKey;

  bool simulateError;
  bool _hasKey;

  @override
  Future<({bool hasKey, Failure? failure})> hasApiKey() async =>
      (hasKey: _hasKey, failure: null);

  @override
  Future<Failure?> saveApiKey(String apiKey) async {
    if (apiKey.trim().isEmpty) {
      return const LocalFailure('API key tidak boleh kosong.');
    }
    _hasKey = true;
    return null;
  }

  @override
  Future<({String? reply, Failure? failure})> askAssistant({
    required String systemPrompt,
    required String userPrompt,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (simulateError) {
      return (
        reply: null,
        failure: const NetworkFailure(
          'Simulasi gangguan jaringan: layanan AI tidak terjangkau.',
        ),
      );
    }
    if (!_hasKey) {
      return (
        reply: null,
        failure: const AuthFailure('API key AI belum diatur.'),
      );
    }

    final lower = userPrompt.toLowerCase();
    if (lower.contains('uts')) {
      return (
        reply:
            'Berdasarkan pengumuman kampus, UTS Pemrograman Mobile berlangsung '
            '24 November 2026 di Laboratorium 3. Jangan lupa membawa laptop '
            'masing-masing ya!',
        failure: null,
      );
    }
    if (lower.contains('jadwal') || lower.contains('ruang')) {
      return (
        reply:
            'Ada pembaruan jadwal: kelas Pemrograman Mobile TI-3D pindah ke '
            'Ruang A2 pukul 13.00, serta kuliah pengganti Senin di Ruang B1 '
            'pukul 10.00.',
        failure: null,
      );
    }
    return (
      reply:
          'Halo! Saat ini terdapat 3 pengumuman aktif terkait kuliah pengganti '
          'Senin, jadwal UTS Pemrograman Mobile, dan perubahan ruang kelas TI-3D.',
      failure: null,
    );
  }
}
