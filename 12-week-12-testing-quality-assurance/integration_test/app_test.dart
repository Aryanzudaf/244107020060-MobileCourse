import 'package:campus_notify/features/ai_chat/data/ai_chat_repository_impl.dart';
import 'package:campus_notify/features/ai_chat/presentation/providers/ai_chat_providers.dart';
import 'package:campus_notify/features/auth/data/session_store_impl.dart';
import 'package:campus_notify/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_notify/features/push/data/fake_push_service.dart';
import 'package:campus_notify/features/push/presentation/providers/push_providers.dart';
import 'package:campus_notify/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

/// Alur utama lintas layer/fitur: login -> beranda -> cari pengumuman ->
/// buka detail. Platform boundary (storage, push, AI) memakai fake
/// deterministik supaya test tidak bergantung Firebase/perangkat jaringan.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login lalu cari dan buka detail pengumuman', (tester) async {
    final store = MemorySessionStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStoreProvider.overrideWithValue(store),
          pushServiceProvider.overrideWithValue(FakePushService()),
          aiChatRepositoryProvider.overrideWithValue(FakeAiChatRepository()),
        ],
        child: const CampusNotifyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk Kampus'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField).first,
      'aryan@student.polinema.ac.id',
    );
    await tester.enterText(find.byType(TextField).at(1), 'rahasia123');
    await tester.tap(find.text('Masuk'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(find.text('Pengumuman Kampus'), findsOneWidget);

    await tester.tap(find.text('Cari pengumuman'));
    await tester.pumpAndSettle();
    expect(find.text('Cari Pengumuman'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'jadwal');
    await tester.pumpAndSettle();
    expect(find.text('Jadwal kuliah berubah'), findsOneWidget);
    expect(find.text('Kuliah pengganti Senin'), findsNothing);

    await tester.tap(find.text('Jadwal kuliah berubah'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pindah ke Ruang A2'), findsOneWidget);
  });
}
