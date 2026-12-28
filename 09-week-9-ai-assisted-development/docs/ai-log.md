# AI Log — Fitur Pencarian Pengumuman (Minggu 9)

Nama: Aryan Zuda F (NIM 244107020060, Kelas TI-3D)

Fitur yang ditambahkan: **pencarian judul pengumuman** + empty state,
di proyek `campus_notify` (lanjutan Minggu 7–8, bukan project baru).

## 1. Prompt (formula 5 slot)

```text
Peran: senior Flutter developer.
Konteks: aplikasi campus_notify, feature-first Clean Architecture
  (presentation -> domain <- data), Riverpod 3, GoRouter.
  Entitas: Announcement(id, title, body).
  Repository (domain): getAnnouncement(id) dan listAnnouncements()
  mengembalikan record ({items, failure}) — tanpa exception.
Tugas: tambah pencarian judul pengumuman + empty state.
Batas: jangan ubah arsitektur; filter TIDAK boleh di widget;
  maksimal 80 baris; jangan sentuh auth/FCM.
Output: kode + 3 test case + cara uji.
```

Konteks yang ditempel: struktur folder, isi kontrak repository, dan
entitas `Announcement`. **Tidak** ada token FCM/JWT, `google-services.json`,
atau isi `.env` (diganti placeholder bila perlu).

## 2. Output awal AI (disimpan apa adanya)

```dart
class SearchAnnouncements {
  const SearchAnnouncements();

  List<Announcement> call(List<Announcement> items, String query) {
    if (query.isEmpty) return items;
    return items.where((item) => item.title.contains(query)).toList();
  }
}
```

Kode ini **lolos `flutter analyze`**, terlihat wajar, dan gagal di
pengujian. Ini contoh klasik "yakin tapi salah".

## 3. Verifikasi 6 langkah

| Langkah | Hasil |
| :--- | :--- |
| Baca tiap baris | `contains(query)` peka huruf besar/kecil; query tidak di-`trim` |
| Cek import domain | `lib/features/*/domain` → 0 impor Flutter/Dio/SQLite (grep) |
| Cek API nyata | AI juga mengusulkan `title.contains(query, ignoreCase: true)` → **tidak ada** di Dart (lihat §4) |
| `flutter analyze` | bersih (bug-nya logika, bukan tipe) |
| Test sukses + gagal | 5 unit + 2 widget → **4 gagal** pada versi awal |
| Uji manual | query kosong / cocok / tak cocok (screenshot `screenshots/`) |

## 4. Halusinasi API yang terbukti

AI menyarankan `String.contains(..., ignoreCase: true)` sebagai "cara
resmi Dart". Bukti (dijalankan pada potongan kode terpisah):

```text
> dart analyze probe_hallucination.dart
error - The named parameter 'ignoreCase' isn't defined.
        ... - undefined_named_parameter
1 issue found.
```

Keputusan: **ditolak**, diganti normalisasi lowercase manual.

## 5. Bug yang ditemukan lewat test merah

Test yang ditulis sebelum perbaikan (bukan setelah):

```text
> flutter test test/search_announcements_test.dart test/announcement_list_test.dart
00:00 +1 -1: ...: query huruf kecil mencocokkan judul [E]
  Expected: an object with length of <1>
    Actual: []
     Which: has length of <0>
...
00:00 +1 -3: ...: query dengan spasi tepi diabaikan [E]
...
00:03 +3 -4: Some tests failed.
4 test gagal (3 unit + 1 widget), 3 lulus
```

Akar masalah: judul "Jadwal kuliah berubah" tidak cocok dengan query
"jadwal" karena `String.contains` peka huruf besar/kecil; query
"  UTS  " juga mustahil cocok karena spasi tidak dipangkas.

Perbaikan (kecil, satu tempat):

```dart
final normalized = query.trim().toLowerCase();
if (normalized.isEmpty) return items;
return items
    .where((item) => item.title.toLowerCase().contains(normalized))
    .toList();
```

Bukti setelah perbaikan: `+31: All tests passed!`, `flutter analyze`
bersih.

## 6. Refactor atas kode AI

| Sebelum (AI) | Sesudah (final) | Alasan |
| :--- | :--- | :--- |
| Filter di `ListView.builder` (usulan pertama) | Use case `SearchAnnouncements` di domain | Aturan bisnis harus bisa diuji tanpa widget; widget hanya merender |
| `repo.getAnnouncement` dipakai untuk daftar | `listAnnouncements()` di kontrak repository | Satu method satu maksud; id kosong tidak relevan untuk daftar |
| State query di `setState` lokal | `announcementQueryProvider` (Riverpod) | Query bagian dari state aplikasi; provider daftar otomatis recompute |
| Tanpa empty state | `_Message` untuk empty + error state | Pengguna tahu bedanya "loading", "kosong", dan "gagal" |

## 7. Saran AI yang ditolak

| Saran | Alasan ditolak |
| :--- | :--- |
| `contains(query, ignoreCase: true)` | API tidak ada (bukti `dart analyze` di §4) |
| Filter langsung di widget dengan `setState` | Melanggar batas layer Minggu 7 dan tidak bisa diuji tanpa widget; query juga hilang saat halaman di-remount |
| `query.toLowerCase()` saja tanpa `trim()` | Query berspasi ("  UTS  ") menghasilkan empty state palsu — sudah dibuktikan test |
| Query disimpan di `SharedPreferences` | Berlebihan: query pencarian bukan preferensi yang perlu bertahan antar sesi; menambah I/O tanpa manfaat |

## 8. Keputusan per file

| File | Keputusan |
| :--- | :--- |
| `domain/usecases/search_announcements.dart` | **Terima + perbaiki manual** (AI: case-sensitive) |
| `domain/repositories/announcement_repository.dart` | **Tulis manual** (tambah `listAnnouncements`, kontrak record) |
| `data/announcement_repository_impl.dart` | **Terima + sesuaikan** dengan kontrak |
| `presentation/providers/announcements_providers.dart` | **Terima + refactor** (query notifier + list provider) |
| `presentation/pages/announcement_list_page.dart` | **Terima + refactor** (empty/error state, tanpa logika filter) |
| `test/search_announcements_test.dart` | **Tulis manual** (5 kasus termasuk spasi & kapital) |
| `test/announcement_list_test.dart` | **Tulis manual** (empty state + kapital di widget) |

## 9. Hasil akhir

```text
flutter analyze                                         -> No issues found!
dart format --output=none --set-exit-if-changed lib test -> 0 changed
flutter test                                            -> +31: All tests passed!
```

## 10. Refleksi

1. **Halusinasi yang ditemukan:** `contains(ignoreCase: true)` — dibuktikan
   `dart analyze` menolak parameter itu; ditambah bug case-sensitive di
   implementasi awal yang terbukti lewat 4 test merah.
2. **Prompt paling membantu:** versi 5 slot dengan batas eksplisit
   ("filter tidak boleh di widget"). Tanpa batas itu, AI menaruh filter
   di `ListView.builder`.
3. **Refactor pada kode AI:** memindahkan filter ke use case domain dan
   mengganti state lokal `setState` dengan provider, sehingga daftar
   otomatis ikut berubah saat query berubah.
4. **Keputusan tersulit:** menolak saran menyimpan query di
   `SharedPreferences`. Terlihat "lengkap", tetapi menambah I/O dan
   memperluas permukaan bug tanpa kebutuhan nyata.
