import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/failures.dart';
import '../../data/announcement_repository_impl.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/repositories/announcement_repository.dart';
import '../../domain/usecases/get_announcement.dart';
import '../../domain/usecases/search_announcements.dart';

// ============================================================================
// Dependency injection: satu-satunya tempat wiring.
// ============================================================================

final announcementRepositoryProvider = Provider<AnnouncementRepository>(
  (ref) => AnnouncementRepositoryImpl(),
);

final getAnnouncementProvider = Provider<GetAnnouncement>(
  (ref) => GetAnnouncement(ref.watch(announcementRepositoryProvider)),
);

final searchAnnouncementsProvider = Provider<SearchAnnouncements>(
  (ref) => const SearchAnnouncements(),
);

/// Query pencarian sebagai state UI (teks yang diketik pengguna).
/// Nilai awal dari `?q=` supaya screenshot/demo deterministik.
class AnnouncementQueryNotifier extends Notifier<String> {
  @override
  String build() => Uri.base.queryParameters['q'] ?? '';

  void setQuery(String value) => state = value;
}

final announcementQueryProvider =
    NotifierProvider<AnnouncementQueryNotifier, String>(
      AnnouncementQueryNotifier.new,
    );

/// Daftar pengumuman yang sudah difilter di domain (bukan di widget).
final announcementListProvider = FutureProvider<List<Announcement>>((
  ref,
) async {
  final query = ref.watch(announcementQueryProvider);
  final result = await ref
      .watch(announcementRepositoryProvider)
      .listAnnouncements();
  final failure = result.failure;
  if (failure != null) throw failure;
  final items = result.items ?? const <Announcement>[];
  return ref.watch(searchAnnouncementsProvider).call(items, query);
}, retry: (_, _) => null);

/// Presentation state: hasil use case per id. Failure sengaja dilempar
/// sebagai error state sehingga UI hanya perlu menampilkan `message`.
///
/// `retry` dimatikan: failure di sini deterministik (data statis — id tak
/// dikenal akan selalu gagal), sehingga retry otomatis Riverpod 3 (backoff
/// hingga 10x, total ±40 dtk spinner) hanya menunda error state yang pasti.
/// Untuk sumber transient (jaringan), teruskan `retry` default.
final announcementProvider = FutureProvider.family<Announcement, String>((
  ref,
  id,
) async {
  final result = await ref.watch(getAnnouncementProvider).call(id);
  final failure = result.failure;
  if (failure != null) throw failure;
  // Kontrak repository: sukses WAJIB membawa entity. Jangan pakai `!` —
  // null-check error bukan pesan yang bisa ditampilkan ke pengguna.
  final announcement = result.announcement;
  if (announcement == null) {
    throw const LocalFailure('Data pengumuman kosong.');
  }
  return announcement;
}, retry: (_, _) => null);
