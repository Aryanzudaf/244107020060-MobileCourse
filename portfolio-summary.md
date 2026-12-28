# Portfolio Summary

Ringkasan portofolio praktikum Pemrograman Mobile — Aryan Zuda F
(NIM 244107020060, Kelas TI-3D, D4 Teknik Informatika, JTI Polinema).

## Selesai

- **Minggu 1** (`01-week-1-mobile-development-ecosystem-flutter-refresh/`):
  latihan Dart null safety + aplikasi kartu profil + `flutter analyze`
  bersih + 3 test lolos.
- **Minggu 2** (`02-week-2-declarative-ui-responsive-design/`):
  Academic Overview responsif (1/2 kolom), tema terang/gelap,
  `CupertinoSwitch`, `Semantics`, `flutter analyze` bersih + 4 test lolos.

- **Minggu 3** (`03-week-3-navigation-state-management/`):
  GoRouter multi-halaman + Riverpod ToDo (filter, `AsyncValue`
  loading/error/success, retry manual), `flutter analyze` bersih
  + 7 test lolos.

- **Minggu 4** (`04-week-4-networking-rest-api/`):
  Dio terpusat + repository + `AsyncValue` 4 state + pagination
  + detail/komentar, `flutter analyze` bersih + 12 test lolos.

- **Minggu 5** (`05-week-5-local-storage-offline-first/`):
  SharedPreferences + SQLite + dirty flag + sync + cache-first,
  `flutter analyze` bersih + 9 test lolos.

- **Minggu 6** (`06-week-6-authentication-security-fcm/`):
  mock auth + guard route + secure storage + Dio refresh-once + FCM
  (Fake deterministik), `flutter analyze` bersih + 12 test lolos.

- **Minggu 7** (`07-week-7-clean-architecture/`):
  refactor `campus_notify` ke Clean Architecture feature-first
  (domain/data/presentation per fitur, interface + use case + DI
  Riverpod + `Failure`), tiga grep sterilitas nol hasil,
  `flutter analyze` bersih + 21 test lolos.

- **Minggu 8** (`08-week-8-mid-project-review/`):
  mid project review — audit Git + migrasi `material_ui`, gate
  `dart format`/analyze/test, empat perbaikan dari review (push
  produksi, notifikasi lokal, token subscription, guard domain),
  plus `docs/ai-review-vs-keputusan.md`, template PR, dan `ci.yml`;
  `flutter analyze` bersih + 24 test lolos.

- **Minggu 9** (`09-week-9-ai-assisted-development/`):
  fitur pencarian judul pengumuman + empty state (filter di domain,
  query di Riverpod), verifikasi output AI via test merah → hijau,
  halusinasi `contains(ignoreCase: true)` ditolak dengan bukti,
  `flutter analyze` bersih + 31 test lolos.

- **Minggu 10** (`10-week-10-ai-feature-integration/`):
  Asisten AI Kampus di `/asisten-ai` (Gemini via Dio, API key di
  `FlutterSecureStorage`, sanitasi PII di domain, fallback lokal + cache +
  kuota), `flutter analyze` bersih + 38 test lolos.

- **Minggu 11** (`11-week-11-performance-optimization/`):
  optimasi `campus_notify` dengan 4 teknik (Riverpod `select`, widget
  `const`, `RepaintBoundary` + `ValueKey`, cache repository), pengukuran
  A/B web Chrome via Playwright + CDP yang hasilnya dilaporkan jujur
  (waktu belum terbukti membaik di luar noise), `flutter analyze` bersih
  + 44 test lolos.

- **Minggu 12** (`12-week-12-testing-quality-assurance/`):
  menambah 15 test QA (11 unit, 4 widget) + 1 skenario integration test,
  menemukan & memperbaiki bug `TextEditingController` disposed pada dialog
  API key, coverage 82,3% (627/762 baris), `flutter analyze` bersih +
  59 test lolos; integration test belum dapat dieksekusi tanpa perangkat
  Android dan didokumentasikan.

- **Minggu 13** (`13-week-13-ci-cd-automation/`):
  workflow GitHub Actions (format, analyze `--fatal-infos`, 59 test +
  coverage, build APK/AAB, upload artefak), versi kandidat `1.1.0+2`,
  build lokal berhasil (APK/AAB 50 MB, SHA-256 dicatat), dua masalah build
  Android diperbaiki (AGP 9.1.1 + core library desugaring); run GitHub belum
  dilakukan karena tidak ada commit/push dan folder app di-ignore.

- **Minggu 14** (`14-week-14-deployment-monitoring/`):
  kandidat beta `1.1.0+3` (AAB 51,5 MiB + APK 50,7 MiB, SHA-256 dicatat),
  telemetry lokal + adapter Firebase Analytics/Crashlytics dengan allowlist
  dan redaksi PII, handler error global, halaman `/telemetry`, izin
  `INTERNET` ditambahkan dan iklan `AD_ID` dihapus; format 0 perubahan,
  analyze bersih, 67 test lulus, coverage 82,4%. Distribusi beta, dashboard
  Firebase, dan uji perangkat belum dijalankan dan dilaporkan jujur.

- **Minggu 15** (`15-week-15-secure-mobile-development/`):
  hardening keamanan `campus_notify` `1.2.0+4`: validasi input/rute,
  HTTPS + allowlist host + redirect mati, pinning SHA-256 opsional,
  `FLAG_SECURE`, manifest `allowBackup=false`/cleartext ditolak, halaman
  `/keamanan`, dan 18 test keamanan; build APK/AAB terobfuscasi (APK
  47,83 MiB, AAB 48,59 MiB, SHA-256 dicatat), format 0 perubahan, analyze
  bersih, 85 test lulus, coverage 83,9%. Pin produksi, uji perangkat,
  backend nyata, dan signing produksi belum tersedia dan dilaporkan jujur.

## Berikutnya

Minggu 16 mengikuti modul codelab. Folder dan `README.md`
placeholder sudah disiapkan; diisi bertahap setiap minggu.
