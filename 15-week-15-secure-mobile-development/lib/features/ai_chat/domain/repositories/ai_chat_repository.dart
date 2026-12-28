import '../../../../core/failures.dart';

/// Kontrak repository untuk integrasi fitur AI Chat Assistant.
///
/// Mengembalikan record `({..., Failure? failure})` agar error dipetakan
/// secara eksplisit tanpa melempar exception ke domain/presentation.
abstract class AiChatRepository {
  /// Mengirim pertanyaan ke LLM API dengan system prompt dan konteks anonim.
  Future<({String? reply, Failure? failure})> askAssistant({
    required String systemPrompt,
    required String userPrompt,
  });

  /// Memeriksa apakah API key sudah tersimpan di secure storage.
  Future<({bool hasKey, Failure? failure})> hasApiKey();

  /// Menyimpan API key secara aman di secure storage.
  Future<Failure?> saveApiKey(String apiKey);
}
