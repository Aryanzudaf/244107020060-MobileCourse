import '../../../../core/failures.dart';
import '../repositories/ai_chat_repository.dart';

/// Hasil pemanggilan Asisten AI Kampus beserta penanda apakah fallback lokal
/// dipakai (misalnya saat offline, API key kosong, atau kuota tercapai).
typedef AssistantReply = ({String reply, bool isFallback, Failure? failure});

/// Use case domain untuk menanyakan informasi kampus ke AI Assistant.
///
/// Tanggung jawab:
/// 1. Validasi & normalisasi pertanyaan (`trim`, tolak input kosong).
/// 2. Perlindungan privasi: menyensor pola NIK (16 digit) dan nomor HP
///    sebelum dikirim ke AI API eksternal.
/// 3. Menyusun system prompt ringkas + konteks pengumuman anonim.
/// 4. Menyediakan fallback deterministik berbasis pengumuman lokal bila
///    layanan AI gagal/offline.
class AskCampusAssistant {
  const AskCampusAssistant(this._repository);

  final AiChatRepository _repository;

  static const int maxPromptLength = 300;

  static const String systemPrompt =
      'Kamu adalah Asisten Kampus Polinema yang ramah. '
      'Jawab dalam Bahasa Indonesia secara ringkas (maksimal 3 kalimat) '
      'berdasarkan konteks pengumuman yang diberikan. '
      'Jangan pernah meminta atau mengulang data pribadi seperti NIK, '
      'nomor telepon, atau alamat.';

  static final RegExp _nikPattern = RegExp(r'\b\d{16}\b');
  static final RegExp _phonePattern = RegExp(r'\b(?:\+62|62|08)\d{8,12}\b');

  /// Menyensor data sensitif (NIK / nomor HP) sebelum dikirim ke API eksternal.
  String sanitizePii(String input) {
    return input
        .replaceAll(_nikPattern, '[NIK-DISENSOR]')
        .replaceAll(_phonePattern, '[NO-HP-DISENSOR]');
  }

  Future<AssistantReply> call({
    required String question,
    required List<({String title, String body})> announcements,
  }) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty) {
      return (
        reply: 'Silakan tulis pertanyaan terlebih dahulu.',
        isFallback: true,
        failure: const LocalFailure('Pertanyaan tidak boleh kosong.'),
      );
    }

    final bounded = trimmed.length > maxPromptLength
        ? trimmed.substring(0, maxPromptLength)
        : trimmed;
    final sanitizedQuestion = sanitizePii(bounded);

    final contextLines = announcements
        .map((a) => '- ${a.title}: ${a.body}')
        .join('\n');
    final userPrompt =
        'Konteks pengumuman kampus:\n'
        '${contextLines.isEmpty ? '- (belum ada pengumuman)' : contextLines}\n\n'
        'Pertanyaan mahasiswa: $sanitizedQuestion';

    final result = await _repository.askAssistant(
      systemPrompt: systemPrompt,
      userPrompt: userPrompt,
    );

    if (result.failure == null &&
        result.reply != null &&
        result.reply!.trim().isNotEmpty) {
      return (reply: result.reply!.trim(), isFallback: false, failure: null);
    }

    // Fallback deterministik: cari kata kunci di pengumuman lokal agar user
    // tetap mendapat jawaban bermanfaat meski API error/offline.
    final fallbackText = _buildLocalFallback(sanitizedQuestion, announcements);
    return (reply: fallbackText, isFallback: true, failure: result.failure);
  }

  String _buildLocalFallback(
    String question,
    List<({String title, String body})> announcements,
  ) {
    final tokens = question
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.length >= 3)
        .toList();

    for (final item in announcements) {
      final haystack = '${item.title} ${item.body}'.toLowerCase();
      if (tokens.any(haystack.contains)) {
        return 'Mode offline aktif (layanan AI tidak tersedia). '
            'Info terkait dari pengumuman lokal — ${item.title}: ${item.body}';
      }
    }

    return 'Mode offline aktif: layanan AI sedang sibuk atau API key belum '
        'diatur. Silakan buka menu "Cari pengumuman" untuk melihat daftar '
        'pengumuman terbaru.';
  }
}
