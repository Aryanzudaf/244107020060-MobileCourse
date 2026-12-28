/// Entitas pesan obrolan antara pengguna dan Asisten AI Kampus.
///
/// Murni Dart — tanpa ketergantungan framework agar domain layer tetap bersih.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isFallback = false,
  });

  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isFallback;
}
