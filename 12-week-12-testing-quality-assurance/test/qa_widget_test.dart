import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/ai_chat/data/ai_chat_repository_impl.dart';
import 'package:campus_notify/features/ai_chat/presentation/pages/ai_chat_page.dart';
import 'package:campus_notify/features/ai_chat/presentation/providers/ai_chat_providers.dart';
import 'package:campus_notify/features/announcements/domain/entities/announcement.dart';
import 'package:campus_notify/features/announcements/domain/repositories/announcement_repository.dart';
import 'package:campus_notify/features/announcements/presentation/pages/announcement_list_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcements_providers.dart';
import 'package:campus_notify/features/auth/data/session_store_impl.dart';
import 'package:campus_notify/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_notify/features/push/data/fake_push_service.dart';
import 'package:campus_notify/features/push/presentation/providers/push_providers.dart';
import 'package:campus_notify/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FailingAnnouncementRepository implements AnnouncementRepository {
  var calls = 0;

  @override
  Future<({Announcement? announcement, Failure? failure})> getAnnouncement(
    String id,
  ) async => (announcement: null, failure: const LocalFailure('gagal baca'));

  @override
  Future<({List<Announcement>? items, Failure? failure})>
  listAnnouncements() async {
    calls++;
    return (items: null, failure: const LocalFailure('database tidak siap'));
  }
}

void main() {
  testWidgets('login valid membuka beranda, logout kembali ke login', (
    tester,
  ) async {
    final store = MemorySessionStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStoreProvider.overrideWithValue(store),
          pushServiceProvider.overrideWithValue(FakePushService()),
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
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('Pengumuman Kampus'), findsOneWidget);
    expect(await store.readAccess(), isNotNull);

    await tester.tap(find.byIcon(Icons.logout_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Masuk Kampus'), findsOneWidget);
    expect(await store.readAccess(), isNull);
    expect(await store.readRefresh(), isNull);
  });

  testWidgets('pencarian daftar merespons ketikan dan tombol hapus', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AnnouncementListPage())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kuliah pengganti Senin'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'jadwal');
    await tester.pumpAndSettle();

    expect(find.text('Jadwal kuliah berubah'), findsOneWidget);
    expect(find.text('Kuliah pengganti Senin'), findsNothing);
    expect(find.byTooltip('Hapus pencarian'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();

    expect(find.text('Kuliah pengganti Senin'), findsOneWidget);
    expect(find.byTooltip('Hapus pencarian'), findsNothing);
  });

  testWidgets('daftar menampilkan error dan tombol Coba lagi', (tester) async {
    final repo = _FailingAnnouncementRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [announcementRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: AnnouncementListPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('database tidak siap'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(repo.calls, 1);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(find.text('database tidak siap'), findsOneWidget);
  });

  testWidgets('dialog API key menyimpan kunci lewat repository', (
    tester,
  ) async {
    final repo = FakeAiChatRepository(initialHasKey: false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [aiChatRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: AiChatPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Atur API Key'));
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan API Key AI'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Gemini API Key'),
      '  kunci-rahasia  ',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('API key berhasil disimpan dengan aman.'), findsOneWidget);
    expect((await repo.hasApiKey()).hasKey, isTrue);
  });
}
