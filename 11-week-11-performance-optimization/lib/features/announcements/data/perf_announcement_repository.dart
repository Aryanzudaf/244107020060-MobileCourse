import '../../../../core/failures.dart';
import '../domain/entities/announcement.dart';
import '../domain/repositories/announcement_repository.dart';

/// Daftar pengumuman sintetis untuk pengukuran performa (`?perf=N`).
///
/// Aplikasi produksi hanya memuat 3 pengumuman statis, sehingga beban
/// daftar terlalu kecil untuk menunjukkan perbedaan optimasi. Repository
/// ini menghasilkan N item deterministik supaya skenario scroll/pencarian
/// mewakili data nyata. Dipasang hanya dari composition root saat
/// parameter `perf` ada — jalur produksi biasa tidak pernah memakainya.
class PerfAnnouncementRepository implements AnnouncementRepository {
  PerfAnnouncementRepository({required this.size})
      : assert(size > 0, 'size harus positif');

  final int size;

  List<Announcement>? _items;

  static const _judul = [
    'Kuliah pengganti',
    'UTS Pemrograman Mobile',
    'Jadwal kuliah berubah',
    'Seminar nasional',
    'Praktikum dipindah',
  ];

  List<Announcement> _generate() => List.generate(size, (i) {
        final n = i + 1;
        return Announcement(
          id: '$n',
          title: 'Pengumuman $n · ${_judul[i % _judul.length]}',
          body:
              'Isi pengumuman nomor $n untuk pengukuran performa daftar. '
              'Paragraf kedua memastikan tinggi baris melebihi satu baris '
              'sehingga tata letak daftar realistis.',
        );
      });

  @override
  Future<({Announcement? announcement, Failure? failure})> getAnnouncement(
    String id,
  ) async {
    for (final item in _items ??= List.unmodifiable(_generate())) {
      if (item.id == id) return (announcement: item, failure: null);
    }
    return (
      announcement: null,
      failure: NotFoundFailure('Pengumuman $id tidak ditemukan'),
    );
  }

  @override
  Future<({List<Announcement>? items, Failure? failure})>
      listAnnouncements() async {
    // Dibuat sekali lalu dipakai ulang: pembuatan data bukan objek yang
    // diukur di sini (yang diukur adalah biaya membangun/mengecat UI).
    return (items: _items ??= List.unmodifiable(_generate()), failure: null);
  }
}
