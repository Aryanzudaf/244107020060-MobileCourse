import 'package:campus_notify/features/announcements/data/announcement_repository_impl.dart';
import 'package:campus_notify/features/announcements/domain/usecases/search_announcements.dart';
import 'package:campus_notify/features/announcements/presentation/pages/announcement_list_page.dart';
import 'package:campus_notify/features/announcements/presentation/providers/announcements_providers.dart';
import 'package:campus_notify/features/push/data/fake_push_service.dart';
import 'package:campus_notify/features/push/presentation/pages/home_page.dart';
import 'package:campus_notify/features/push/presentation/providers/push_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Penghitung build untuk halaman probe di bawah.
int _probeBuilds = 0;

/// Meniru pola **sebelum** optimasi: `ref.watch` provider ada di level
/// `build()` halaman sehingga satu ketikan membangun ulang seluruh
/// halaman. Sengaja hanya ada di test — versi produksinya sudah pindah
/// ke `Consumer` + `select`.
class _PageLevelWatchPage extends ConsumerWidget {
  const _PageLevelWatchPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    _probeBuilds++;
    final query = ref.watch(announcementQueryProvider);
    return Scaffold(
      appBar: AppBar(title: Text('probe: $query')),
      body: const SizedBox.shrink(),
    );
  }
}

void main() {
  testWidgets(
    'before/after: ketikan membangun ulang halaman lama, bukan yang optimasi',
    (tester) async {
      // --- SEBELUM: watch di level halaman ---
      _probeBuilds = 0;
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: _PageLevelWatchPage())),
      );
      await tester.pumpAndSettle();
      expect(_probeBuilds, 1);

      final probeScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      final probeContainer = ProviderScope.containerOf(
        tester.element(find.byType(_PageLevelWatchPage)),
      );
      probeContainer
          .read(announcementQueryProvider.notifier)
          .setQuery('jadwal');
      await tester.pumpAndSettle();

      final probeRebuilt = !identical(
        probeScaffold,
        tester.widget<Scaffold>(find.byType(Scaffold)),
      );
      expect(probeRebuilt, isTrue, reason: 'pola lama harus rebuild');
      expect(_probeBuilds, greaterThan(1), reason: 'pola lama: build berulang');

      // --- SESUDAH: halaman optimasi yang sama ---
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: AnnouncementListPage())),
      );
      await tester.pumpAndSettle();

      final optScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      final optContainer = ProviderScope.containerOf(
        tester.element(find.byType(AnnouncementListPage)),
      );
      optContainer.read(announcementQueryProvider.notifier).setQuery('uts');
      await tester.pumpAndSettle();

      expect(
        identical(optScaffold, tester.widget<Scaffold>(find.byType(Scaffold))),
        isTrue,
        reason: 'pola optimasi: Scaffold tidak dibangun ulang',
      );
      expect(
        _probeBuilds,
        greaterThan(1),
        reason: 'probe tidak ikut terpengaruh',
      );
    },
  );

  test(
    'listAnnouncements mengembalikan instance list cache yang identik',
    () async {
      final repo = AnnouncementRepositoryImpl();
      final first = await repo.listAnnouncements();
      final second = await repo.listAnnouncements();

      expect(first.items, isNotNull);
      expect(identical(first.items, second.items), isTrue);
    },
  );

  test(
    'benchmark 1000x listAnnouncements + SearchAnnouncements tetap ringan',
    () async {
      final repo = AnnouncementRepositoryImpl();
      const search = SearchAnnouncements();

      // Panaskan JIT: iterasi awal masih memicu kompilasi sehingga tidak
      // mewakili biaya sebenarnya.
      for (var i = 0; i < 200; i++) {
        final res = await repo.listAnnouncements();
        search.call(res.items!, 'jadwal');
      }

      // Ambil nilai terendah dari 5 percobaan. Beban sesaat mesin menaikkan
      // waktu, sedangkan nilai terendah paling mendekati biaya riil — jadi
      // hasilnya stabil walau mesin sedang sibuk.
      var best = 1 << 30;
      for (var run = 0; run < 5; run++) {
        final sw = Stopwatch()..start();
        for (var i = 0; i < 1000; i++) {
          final res = await repo.listAnnouncements();
          search.call(res.items!, i.isEven ? 'jadwal' : 'uts');
        }
        sw.stop();
        if (sw.elapsedMilliseconds < best) best = sw.elapsedMilliseconds;
      }

      // Batas longgar disengaja: angka absolut bergantung mesin, jadi uji ini
      // hanya menangkap regresi patologis (mis. daftar dibangun ulang tiap
      // panggilan pada skala besar), bukan selisih mikrodetik.
      expect(best, lessThan(250), reason: 'terbaik=${best}ms');
    },
  );

  testWidgets(
    'AnnouncementListPage membungkus tiap item dengan RepaintBoundary',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: AnnouncementListPage())),
      );
      await tester.pumpAndSettle();

      // 3 item pengumuman masing-masing memiliki RepaintBoundary ber-ValueKey.
      expect(find.byKey(const ValueKey('1')), findsOneWidget);
      expect(find.byKey(const ValueKey('2')), findsOneWidget);
      expect(find.byKey(const ValueKey('3')), findsOneWidget);
    },
  );

  testWidgets('mengetik pencarian tidak me-rebuild Scaffold maupun AppBar', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AnnouncementListPage())),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AnnouncementListPage)),
    );
    final scaffoldBefore = tester.widget<Scaffold>(find.byType(Scaffold));
    final appBarBefore = tester.widget<AppBar>(find.byType(AppBar));
    expect(find.text('Jadwal kuliah berubah'), findsOneWidget);

    // Sebelum optimasi `ref.watch(announcementQueryProvider)` berada di
    // build() halaman, jadi tiap ketikan membangun ulang Scaffold + AppBar.
    container.read(announcementQueryProvider.notifier).setQuery('jadwal');
    await tester.pumpAndSettle();

    // Scope rebuild menyusut: hanya Consumer kotak pencarian dan badan
    // daftar yang dibangun ulang.
    expect(
      identical(scaffoldBefore, tester.widget<Scaffold>(find.byType(Scaffold))),
      isTrue,
    );
    expect(
      identical(appBarBefore, tester.widget<AppBar>(find.byType(AppBar))),
      isTrue,
    );

    // Optimasi tidak mematikan fungsi: daftar tetap terfilter.
    expect(find.text('Jadwal kuliah berubah'), findsOneWidget);
    expect(find.text('Kuliah pengganti Senin'), findsNothing);
    expect(find.text('UTS Pemrograman Mobile'), findsNothing);
  });

  testWidgets('HomePage tidak me-rebuild tombol aksi saat banner ditutup', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [pushServiceProvider.overrideWithValue(FakePushService())],
        child: MaterialApp(home: HomePage(onLogout: () {})),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomePage)),
    );
    // Jalur produksi: notifikasi masuk -> kontrak `PushService.onBanner`
    // -> state banner -> UI. Sengaja bukan setter khusus test supaya
    // pengujian ikut memverifikasi wiring asli.
    await container.read(pushUiProvider.notifier).setup();
    await container.read(pushServiceProvider).simulateIncoming('/pengumuman/3');
    await tester.pumpAndSettle();

    expect(find.textContaining('Jadwal kuliah berubah'), findsOneWidget);
    final actionButtonsBefore = tester.widget<Widget>(
      find.text('Tanya Asisten AI'),
    );

    container.read(pushUiProvider.notifier).dismissBanner();
    await tester.pumpAndSettle();

    expect(find.textContaining('Jadwal kuliah berubah'), findsNothing);
    final actionButtonsAfter = tester.widget<Widget>(
      find.text('Tanya Asisten AI'),
    );
    // Widget const tidak dibuat ulang saat banner berubah.
    expect(identical(actionButtonsBefore, actionButtonsAfter), isTrue);
  });
}
