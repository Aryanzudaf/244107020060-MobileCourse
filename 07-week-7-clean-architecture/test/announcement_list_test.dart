import 'package:campus_notify/features/announcements/presentation/pages/announcement_list_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcements_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('daftar menampilkan pengumuman lalu empty state', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AnnouncementListPage())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kuliah pengganti Senin'), findsOneWidget);
    expect(find.text('Jadwal kuliah berubah'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AnnouncementListPage)),
    );
    container.read(announcementQueryProvider.notifier).setQuery('zzz-tak-ada');
    await tester.pumpAndSettle();

    expect(find.textContaining('Tidak ada pengumuman'), findsOneWidget);
    expect(find.text('Kuliah pengganti Senin'), findsNothing);
  });

  testWidgets('pencarian mengabaikan huruf besar/kecil di widget', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AnnouncementListPage())),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AnnouncementListPage)),
    );
    container.read(announcementQueryProvider.notifier).setQuery('JADWAL');
    await tester.pumpAndSettle();

    expect(find.text('Jadwal kuliah berubah'), findsOneWidget);
    expect(find.text('UTS Pemrograman Mobile'), findsNothing);
  });
}
