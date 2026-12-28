# AI Review vs Keputusan Final — Minggu 8

Nama: Aryan Zuda F (NIM 244107020060, Kelas TI-3D)

Dokumen ini menyimpan prompt, ringkasan output awal AI, dan keputusan
akhir beserta buktinya. Aturan yang dipakai: **saran AI tidak berlaku
sampai ada bukti** (grep, test gagal, atau reproduksi manual) dan tidak
boleh melanggar dependency rule Minggu 7.

## 1. Prompt yang dipakai

```text
Review PR Flutter ini sebagai senior Flutter dev.
Konteks: feature-first Clean Architecture (presentation -> domain <- data),
Riverpod 3, GoRouter, flutter_secure_storage, FCM.
Fokus: kebenaran, arsitektur, dan test. Abaikan style.
Berikan 5 temuan teratas + level (blocker/saran)
+ alasan + usulan potongan kode perbaikan.
```

Prompt dijalankan pada proyek `campus_notify` (hasil Minggu 7). Output
awal berisi 7 temuan; 5 di antaranya diminta sebagai "teratas".

## 2. Ringkasan output awal AI

1. (blocker) `pushServiceProvider` default melempar `UnimplementedError`,
   sedangkan `main()` hanya meng-override di cabang demo → rilis kosong.
2. (blocker) `initLocalNotifications()` tidak pernah dipanggil.
3. (saran) Perlu `try/catch` di `PushUiNotifier.setup()` karena
   `requestPermission()`/`getToken()` bisa melempar di perangkat tanpa
   konfigurasi Firebase.
4. (saran) `onTokenRefresh.listen()` tanpa `cancel()` → token ganda.
5. (saran) `result.announcement!` sebaiknya tidak dipakai.
6. (saran) Validasi email di use case tapi `trim` di widget.
7. (style) Ganti import `material.dart` menjadi `material_ui`, dan
   pindahkan `apiClientProvider` keluar dari presentation.

## 3. Verifikasi tiap temuan

| # | Klaim AI | Cara verifikasi | Terbukti? |
| :-- | :--- | :--- | :---: |
| 1 | Rilis tanpa push service | baca `main()`: `runApp(const ProviderScope(child: CampusNotifyApp()))` tanpa override; `pushServiceProvider` melempar | ✅ |
| 2 | Init notifikasi lokal tidak dipanggil | `grep initLocalNotifications lib` → hanya definisi, 0 pemanggil | ✅ |
| 3 | `setup()` tanpa penanganan error | `_local.show` + izin runtime bisa gagal; tidak ada `try` di `setup()` | ✅ |
| 4 | Subscription token menumpuk | `grep onTokenRefresh` → satu `listen()` tanpa referensi subscription | ✅ |
| 5 | Null-assertion pada kontrak | `grep "announcement!"` → 1 hasil di provider | ✅ |
| 6 | Trim hanya di widget | `grep "\.trim()"` di `login_page.dart`; use case memakai `email` mentah | ✅ |
| 7a | Migrasi `material_ui` | `flutter analyze` → 5 `deprecated_member_use`; pesan deprecation menyebut `material_ui` | ✅ |
| 7b | Pindahkan `apiClientProvider` | grep `package:dio` di presentation → 1 file (provider DI) | ✅ (tapi lihat #6 di tabel keputusan) |

## 4. Keputusan final

| # | Temuan | Keputusan | Alasan teknis |
| :-- | :--- | :--- | :--- |
| 1 | Push service produksi | **Diterima (fix)** | Tanpa override, beranda memanggil provider yang melempar — gagal di perangkat, bukan hanya di test |
| 2 | Init notifikasi lokal | **Diterima (fix)** | `show()` sebelum `initialize()` tidak menampilkan apa pun |
| 3 | `try/catch` di `setup()` | **Diterima (fix)** | Perangkat tanpa `google-services.json` akan menghasilkan Future error tak tertangani; UI kini menampilkan "Push nonaktif: …" |
| 4 | Cancel subscription token | **Diterima (fix)** | `setup()` dipanggil dari `initState`; remount halaman = `POST /devices` ganda |
| 5 | Hapus null-assertion | **Diterima (fix)** | Kontrak dilanggar → `LocalFailure` yang bisa ditampilkan, bukan `_TypeError` |
| 6 | Trim di domain | **Diterima (fix)** | Use case bisa dipanggil dari tempat lain (mis. login otomatis); aturan bisnis tidak boleh bergantung pada satu widget |
| 7a | Migrasi `material_ui` | **Diterima (fix)** | Deprecation akan menjadi error di SDK berikutnya; `// ignore` hanya menunda |
| 7b | Pindahkan `apiClientProvider` | **Ditolak (ditunda)** | Provider itu memang composition root yang sudah didokumentasikan Minggu 7; memindahkannya ke `data/` akan membuat data layer mengimpor Riverpod hanya untuk DI. Rencana: satu `lib/di.dart` di Minggu 9 |

Saran AI yang **ditolak** dan alasannya (wajib minimal satu):

- **"Cukup tambahkan `// ignore: deprecated_member_use`"** — ditolak.
  Analisis tetap bersih secara tampilan, tetapi utangnya tetap ada dan
  akan jadi error saat `material.dart` dihapus. Migrasi 5 file lebih
  murah sekarang.
- **"Pakai `late final GoRouter _router` agar tidak nullable"** — ditolak.
  Itu nitpick style: bug asli Minggu 6 adalah router dibuat ulang setiap
  `build`, bukan soal nullable. Guard `if (_router == null || _loggedIn != loggedIn)`
  lebih jelas menunjukkan alasan pembuatan ulang.
- **"Pindahkan `apiErrorMessage` (yang memakai Dio) ke domain agar UI
  bisa memakainya langsung"** — ditolak. `domain` tidak boleh mengenal
  Dio; itu melanggar dependency rule yang justru jadi inti Minggu 7.
  Solusi benar: data layer mengubah exception menjadi `Failure`.

## 5. Bukti setelah perbaikan

```text
flutter analyze                                            -> No issues found!
dart format --output=none --set-exit-if-changed lib test    -> 0 changed
flutter test                                               -> 24 tests, All tests passed!
```

Test regresi baru (menutup temuan #3, #5, #6):

- `review_fixes_test.dart` → `Login` memangkas spasi email.
- `review_fixes_test.dart` → provider pengumuman tidak memakai
  null-assertion (mengembalikan `LocalFailure`).
- `review_fixes_test.dart` → `setup()` yang gagal tidak melempar dan
  menandai izin "tidak tersedia".

## 6. Refleksi

- Review AI paling berguna untuk **jalur yang tidak pernah dieksekusi
  test** (produksi, perangkat tanpa Firebase) — justru di situ manusia
  paling malas memeriksa sendiri.
- Saran AI paling berbahaya adalah yang **terlihat rapi tapi melanggar
  arsitektur** (memindahkan dependensi Dio ke domain). Tanpa aturan
  dependency yang tertulis, saran seperti ini mudah diterima.
- Yang tetap tidak bisa diselesaikan AI: proses tim (branch `develop`,
  PR, reviewer). Itu pekerjaan sosial, bukan pekerjaan kode.
