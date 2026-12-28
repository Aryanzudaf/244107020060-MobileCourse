import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../announcements/presentation/providers/announcements_providers.dart';
import '../../data/ai_chat_repository_impl.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/ai_chat_repository.dart';
import '../../domain/usecases/ask_campus_assistant.dart';

final aiChatRepositoryProvider = Provider<AiChatRepository>(
  (ref) => AiChatRepositoryImpl(),
);

final askCampusAssistantProvider = Provider<AskCampusAssistant>(
  (ref) => AskCampusAssistant(ref.watch(aiChatRepositoryProvider)),
);

class AiChatState {
  const AiChatState({
    required this.messages,
    this.isLoading = false,
    this.hasApiKey = false,
    this.lastError,
  });

  final List<ChatMessage> messages;
  final bool isLoading;
  final bool hasApiKey;
  final String? lastError;

  AiChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    bool? hasApiKey,
    String? Function()? lastError,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      hasApiKey: hasApiKey ?? this.hasApiKey,
      lastError: lastError != null ? lastError() : this.lastError,
    );
  }
}

class AiChatNotifier extends Notifier<AiChatState> {
  int _nextId = 1;

  @override
  AiChatState build() {
    Future.microtask(_init);
    return AiChatState(
      messages: [
        ChatMessage(
          id: 'welcome',
          text:
              'Halo! Saya Asisten AI Kampus. Tanyakan jadwal kuliah, UTS, '
              'atau ringkasan pengumuman terbaru.',
          isUser: false,
          timestamp: DateTime(2026, 12, 12, 9, 0),
        ),
      ],
    );
  }

  Future<void> _init() async {
    final keyStatus = await ref.read(aiChatRepositoryProvider).hasApiKey();
    state = state.copyWith(hasApiKey: keyStatus.hasKey);

    final initialQuery = Uri.base.queryParameters['ai_q'];
    if (initialQuery != null && initialQuery.trim().isNotEmpty) {
      await sendQuestion(initialQuery);
    }
  }

  Future<void> sendQuestion(String question) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || state.isLoading) return;

    final userMsg = ChatMessage(
      id: 'u-${_nextId++}',
      text: trimmed,
      isUser: true,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isLoading: true,
      lastError: () => null,
    );

    final annResult = await ref
        .read(announcementRepositoryProvider)
        .listAnnouncements();
    final contextItems = (annResult.items ?? const [])
        .map((a) => (title: a.title, body: a.body))
        .toList();

    final reply = await ref
        .read(askCampusAssistantProvider)
        .call(question: trimmed, announcements: contextItems);

    final aiMsg = ChatMessage(
      id: 'a-${_nextId++}',
      text: reply.reply,
      isUser: false,
      timestamp: DateTime.now(),
      isFallback: reply.isFallback,
    );

    state = state.copyWith(
      messages: [...state.messages, aiMsg],
      isLoading: false,
      lastError: () => reply.failure?.message,
    );
  }

  Future<String?> saveApiKey(String key) async {
    final failure = await ref.read(aiChatRepositoryProvider).saveApiKey(key);
    if (failure != null) return failure.message;
    state = state.copyWith(hasApiKey: true, lastError: () => null);
    return null;
  }

  void clearChat() {
    state = state.copyWith(
      messages: [state.messages.first],
      lastError: () => null,
    );
  }
}

final aiChatProvider = NotifierProvider<AiChatNotifier, AiChatState>(
  AiChatNotifier.new,
);
