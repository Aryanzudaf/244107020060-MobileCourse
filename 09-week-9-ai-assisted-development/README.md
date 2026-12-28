# 09 Week 9: AI-assisted Development / Vibe Coding

Minggu 9 menambah **satu fitur kecil dengan bantuan AI** ke proyek
`campus_notify` Minggu 7–8: **pencarian judul pengumuman + empty
state**. Yang dinilai bukan banyaknya kode AI, tetapi proses
verifikasi: prompt, bukti test, refactor ke layer yang benar, dan
keputusan terima/tolak.

Nama: Aryan Zuda F (NIM 244107020060, Kelas TI-3D)

## Fitur

- Halaman `/pengumuman` berisi kotak pencarian + daftar pengumuman.
- Filter berjalan di **use case domain** (`SearchAnnouncements`),
  bukan di widget: query `trim` + case-insensitive.
- **Empty state** khusus (`Tidak ada pengumuman untuk "…"`) terpisah
  dari state loading dan error.
- Query disimpan di provider Riverpod (`announcementQueryProvider`)
  sehingga daftar otomatis dihitung ulang.
- Tombol "Cari pengumuman" ditambahkan di beranda; detail tetap lewat
  `/pengumuman/:id`.

## Bukti proses AI (ringkas)

| Tahap | Hasil |
| :--- | :--- |
| Output awal AI | `items.where((a) => a.title.contains(query))` — analyze bersih, logika salah |
| Halusinasi API | AI menyarankan `contains(query, ignoreCase: true)` → `dart analyze`: *undefined_named_parameter* |
| Test merah | 4 gagal: query "jadwal" tak menemukan "Jadwal…", query "  UTS  " juga gagal |
| Perbaikan | normalisasi `trim().toLowerCase()` di use case |
| Test hijau | **31 test lulus**, analyze bersih |

Detail prompt, output awal, bukti, dan tabel keputusan ada di
[`docs/ai-log.md`](docs/ai-log.md).

## Stack

- Flutter 3.50.0 (Dart 3.13.5), `material_ui`
- `flutter_riverpod` 3, `go_router` 18
- `flutter_test` untuk unit + widget test

## Struktur folder

```text
09-week-9-ai-assisted-development/
├── README.md
├── docs/
│   └── ai-log.md                                  # prompt, output AI, bukti, keputusan
├── lib/                                           # salinan file yang ditambah/diubah
│   ├── main.dart                                  # route baru /pengumuman
│   ├── routes.dart
│   └── features/
│       ├── announcements/
│       │   ├── domain/repositories/announcement_repository.dart   # + listAnnouncements()
│       │   ├── domain/usecases/search_announcements.dart          # aturan pencarian
│       │   ├── data/announcement_repository_impl.dart
│       │   └── presentation/
│       │       ├── pages/announcement_list_page.dart              # daftar + empty state
│       │       └── providers/announcements_providers.dart          # query + list provider
│       └── push/presentation/pages/home_page.dart                 # tombol "Cari pengumuman"
├── test/
│   ├── search_announcements_test.dart             # 5 kasus filter (murni domain)
│   ├── announcement_list_test.dart                # empty state + kapital di widget
│   ├── get_announcement_test.dart                 # fake repo ikut kontrak baru
│   └── review_fixes_test.dart
└── screenshots/
    ├── 01-search-results.png
    ├── 02-search-empty.png
    ├── 03-test-merah.png
    └── 04-analyze-test.png
```

Kode yang dapat dijalankan tetap di
[`07-week-7-clean-architecture/campus_notify/`](../07-week-7-clean-architecture)
(di-ignore Git). Folder `lib/` dan `test/` di sini adalah salinan file
yang berubah pada Minggu 9.

## Cara menjalankan

```bash
cd 07-week-7-clean-architecture/campus_notify
flutter pub get
flutter run -d chrome      # lalu buka /pengumuman
```

Demo deterministik (query awal dari `?q=`):

```text
http://localhost:<port>/?demo=home&q=jadwal#/pengumuman   # ada hasil
http://localhost:<port>/?demo=home&q=zzz#/pengumuman      # empty state
```

## Hasil pengujian

```bash
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test
```

```text
Analyzing campus_notify...  No issues found!
Formatted 36 files (0 changed)
00:12 +31: All tests passed!
```

## Screenshot

| **Hasil pencarian "jadwal"** ![hasil](screenshots/01-search-results.png) | **Empty state ("zzz")** ![kosong](screenshots/02-search-empty.png) |
| --- | --- |

| **Test merah sebelum perbaikan** ![merah](screenshots/03-test-merah.png) | **Analyze + test hijau** ![hijau](screenshots/04-analyze-test.png) |
| --- | --- |

## Tabel terima / tolak (ringkas)

| Usulan AI | Keputusan | Alasan |
| :--- | :--- | :--- |
| Filter di `ListView.builder` + `setState` | **Tolak** | Aturan bisnis di UI; tidak bisa diuji tanpa widget |
| `contains(query, ignoreCase: true)` | **Tolak** | API tidak ada (bukti `dart analyze`) |
| `toLowerCase()` tanpa `trim()` | **Tolak** | Query berspasi → empty state palsu (dibuktikan test) |
| Use case `SearchAnnouncements` di domain | **Terima + refactor** | Bisa diunit-test murni, UI tinggal merender |
| `listAnnouncements()` di kontrak repository | **Tulis manual** | Kontrak record konsisten, tanpa exception |
| Simpan query di `SharedPreferences` | **Tolak** | Menambah I/O tanpa kebutuhan; bukan preferensi |

## Checklist verifikasi mandiri

- [x] Prompt 5 slot + konteks (tanpa secret) tersimpan di `docs/ai-log.md`.
- [x] Minimal 1 temuan AI terbukti benar (case-sensitivity) → diperbaiki + test.
- [x] Minimal 1 temuan AI ditolak dengan alasan teknis (`ignoreCase`, `SharedPreferences`, filter di widget).
- [x] `domain/` tetap bebas Flutter/Dio (grep 0 hasil).
- [x] `flutter analyze` bersih, `dart format` rapi, 31 test hijau.
- [x] Uji manual 3 query (cocok, tak cocok, kosong) + screenshot.

## Refleksi

1. **Halusinasi AI:** `contains(ignoreCase: true)` — dibuktikan dengan
   `dart analyze` (parameter tidak ada) dan implementasi case-sensitive
   yang gagal 5 test.
2. **Prompt paling membantu:** 5 slot dengan batas eksplisit "filter
   tidak boleh di widget"; tanpa itu AI menaruh filter di UI.
3. **Refactor:** filter dipindah ke use case domain, state query dari
   `setState` menjadi provider Riverpod.
4. **Keputusan tersulit:** menolak menyimpan query di
   `SharedPreferences` — terlihat lengkap, tetapi menambah I/O dan
   permukaan bug tanpa kebutuhan.

## Referensi

- [Flutter: Static analysis](https://docs.flutter.dev/tools/using-ide)
- [Riverpod: Getting started](https://riverpod.dev/docs/introduction/getting_started)
- [Dart: `String.contains`](https://api.dart.dev/stable/dart-core/String/contains.html)
- [GitHub Copilot: Best practices](https://docs.github.com/en/copilot/using-copilot/best-practices)
