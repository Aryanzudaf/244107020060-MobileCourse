import 'package:campus_notify/features/ai_chat/data/ai_chat_repository_impl.dart';
import 'package:campus_notify/features/ai_chat/presentation/pages/ai_chat_page.dart';
import 'package:campus_notify/features/ai_chat/presentation/providers/ai_chat_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('menampilkan sambutan, chip saran, dan balasan AI', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aiChatRepositoryProvider.overrideWithValue(FakeAiChatRepository()),
        ],
        child: const MaterialApp(home: AiChatPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Asisten AI Kampus'), findsOneWidget);
    expect(find.text('Kapan jadwal UTS?'), findsOneWidget);

    await tester.tap(find.text('Kapan jadwal UTS?'));
    await tester.pumpAndSettle();

    expect(find.textContaining('24 November 2026'), findsOneWidget);
    expect(find.text('Fallback Lokal'), findsNothing);
  });

  testWidgets('menampilkan banner error dan badge fallback saat AI gagal', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aiChatRepositoryProvider.overrideWithValue(
            FakeAiChatRepository(simulateError: true),
          ),
        ],
        child: const MaterialApp(home: AiChatPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Kapan UTS?');
    await tester.tap(find.text('Kirim'));
    await tester.pumpAndSettle();

    expect(find.text('Fallback Lokal'), findsOneWidget);
    expect(find.textContaining('Mode offline aktif'), findsOneWidget);
    expect(find.byType(MaterialBanner), findsOneWidget);
  });
}
