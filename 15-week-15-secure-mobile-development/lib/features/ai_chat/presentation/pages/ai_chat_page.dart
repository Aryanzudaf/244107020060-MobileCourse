import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/telemetry/telemetry_providers.dart';
import '../../../../routes.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/ai_chat_providers.dart';

/// Halaman `/asisten-ai`: antarmuka chat Asisten AI Kampus dengan
/// fallback lokal, manajemen API key aman, dan proteksi privasi.
///
/// Optimasi Minggu 11:
/// - Menggunakan `Consumer` + `.select(...)` untuk memisahkan rebuild antara
///   AppBar, banner error, daftar pesan, dan input bar.
/// - Setiap `_MessageBubble` dibungkus `RepaintBoundary` dengan `ValueKey`.
class AiChatPage extends ConsumerStatefulWidget {
  const AiChatPage({super.key});

  @override
  ConsumerState<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends ConsumerState<AiChatPage> {
  final _controller = TextEditingController();

  static const _suggestions = [
    'Kapan jadwal UTS?',
    'Ada perubahan jadwal kuliah?',
    'Ringkas pengumuman terbaru',
  ];

  @override
  void initState() {
    super.initState();
    ref
        .read(telemetryServiceProvider)
        .logEvent('screen_view', params: {'screen_name': 'ai_chat'});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = preset ?? _controller.text;
    if (text.trim().isEmpty) return;
    if (preset == null) _controller.clear();
    await ref.read(aiChatProvider.notifier).sendQuestion(text);
  }

  Future<void> _showApiKeyDialog() async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ApiKeyDialog(
        onSave: (key) => ref.read(aiChatProvider.notifier).saveApiKey(key),
      ),
    );
    if (saved == true && mounted) {
      messenger.showSnackBar(
        const SnackBar(content: Text('API key berhasil disimpan dengan aman.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
          onPressed: () => context.go(AppRoutes.home),
        ),
        title: const Text('Asisten AI Kampus'),
        actions: [
          Consumer(
            builder: (context, ref, _) {
              final hasApiKey = ref.watch(
                aiChatProvider.select((s) => s.hasApiKey),
              );
              return IconButton(
                icon: Icon(hasApiKey ? Icons.vpn_key : Icons.vpn_key_outlined),
                tooltip: 'Atur API Key',
                onPressed: _showApiKeyDialog,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Bersihkan chat',
            onPressed: () => ref.read(aiChatProvider.notifier).clearChat(),
          ),
        ],
      ),
      body: Column(
        children: [
          Consumer(
            builder: (context, ref, _) {
              final lastError = ref.watch(
                aiChatProvider.select((s) => s.lastError),
              );
              if (lastError == null) return const SizedBox.shrink();
              return MaterialBanner(
                content: Text('$lastError Menampilkan jawaban mode offline.'),
                leading: Icon(
                  Icons.cloud_off,
                  color: Theme.of(context).colorScheme.error,
                ),
                actions: [
                  TextButton(
                    onPressed: _showApiKeyDialog,
                    child: const Text('Atur Key'),
                  ),
                ],
              );
            },
          ),
          Consumer(
            builder: (context, ref, _) {
              final isLoading = ref.watch(
                aiChatProvider.select((s) => s.isLoading),
              );
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: _suggestions
                      .map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            label: Text(s),
                            onPressed: isLoading ? null : () => _send(s),
                          ),
                        ),
                      )
                      .toList(),
                ),
              );
            },
          ),
          const Expanded(child: _ChatMessageList()),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Consumer(
                builder: (context, ref, _) {
                  final isLoading = ref.watch(
                    aiChatProvider.select((s) => s.isLoading),
                  );
                  return Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          enabled: !isLoading,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: const InputDecoration(
                            hintText: 'Tanya seputar pengumuman kampus...',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: isLoading ? null : () => _send(),
                        icon: const Icon(Icons.send),
                        label: const Text('Kirim'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog memiliki controller sendiri agar controller baru di-dispose setelah
/// animasi route selesai (bug QA: dispose tepat setelah `showDialog` masih
/// dipakai TextField saat animasi keluar).
class _ApiKeyDialog extends StatefulWidget {
  const _ApiKeyDialog({required this.onSave});

  final Future<String?> Function(String key) onSave;

  @override
  State<_ApiKeyDialog> createState() => _ApiKeyDialogState();
}

class _ApiKeyDialogState extends State<_ApiKeyDialog> {
  final _keyController = TextEditingController();
  var _saving = false;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final err = await widget.onSave(_keyController.text);
    if (!mounted) return;
    if (err != null) {
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pengaturan API Key AI'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kunci disimpan terenkripsi di perangkat (Secure Storage) '
            'dan tidak pernah dikirim ke log.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _keyController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Gemini API Key',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _ChatMessageList extends ConsumerWidget {
  const _ChatMessageList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = ref.watch(aiChatProvider.select((s) => s.messages));
    final isLoading = ref.watch(aiChatProvider.select((s) => s.isLoading));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: messages.length + (isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == messages.length) {
          return const _TypingIndicator();
        }
        final msg = messages[index];
        return RepaintBoundary(
          key: ValueKey(msg.id),
          child: _MessageBubble(message: msg),
        );
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final align = message.isUser
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start;
    final bgColor = message.isUser
        ? scheme.primaryContainer
        : message.isFallback
        ? scheme.secondaryContainer
        : scheme.surfaceContainerHighest;

    return Column(
      crossAxisAlignment: align,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 420),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.isFallback)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.offline_bolt_outlined,
                        size: 14,
                        color: scheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Fallback Lokal',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              Text(message.text),
            ],
          ),
        ),
      ],
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 10),
          Text('Asisten AI sedang menyusun jawaban...'),
        ],
      ),
    );
  }
}
