import '../entities/announcement.dart';

/// Aturan pencarian judul pengumuman.
///
/// Hasil verifikasi terhadap output awal AI: `contains(query)` saja
/// **case-sensitive**, sehingga "jadwal" tidak menemukan "Jadwal kuliah
/// berubah" dan query berspasi ("  UTS  ") tidak menemukan apa pun.
/// Query dinormalisasi dulu (trim + lowercase) dan judul dibandingkan
/// dalam bentuk lowercase.
class SearchAnnouncements {
  const SearchAnnouncements();

  List<Announcement> call(List<Announcement> items, String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return items;
    return items
        .where((item) => item.title.toLowerCase().contains(normalized))
        .toList();
  }
}
