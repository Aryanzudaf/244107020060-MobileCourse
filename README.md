# Pemrograman Mobile — JTI Polinema

Dokumentasi praktikum mingguan mata kuliah Pemrograman Mobile, Jurusan Teknologi Informasi, Politeknik Negeri Malang. Semua proyek dikerjakan dengan Flutter SDK dan bahasa Dart.

## Identitas

| | |
| --- | --- |
| Nama | Aryan Zuda F |
| NIM | 244107020060 |
| Kelas | TI-3D |
| Program Studi | Teknik Informatika |
| Jurusan | Teknologi Informasi |
| Institusi | Politeknik Negeri Malang |

## Progres Modul

| Minggu | Topik | Status | Direktori |
| --- | --- | --- | --- |
| 01 | Mobile Development Ecosystem & Flutter Refresh | Selesai | [`01-...`](01-week-1-mobile-development-ecosystem-flutter-refresh) |
| 02 | Declarative UI & Responsive Design | Selesai | [`02-...`](02-week-2-declarative-ui-responsive-design) |
| 03 | Navigation & State Management (Riverpod) | Selesai | [`03-...`](03-week-3-navigation-state-management) |
| 04 | Networking & REST API | Selesai | [`04-...`](04-week-4-networking-rest-api) |
| 05 | Local Storage & Offline-First | Selesai | [`05-...`](05-week-5-local-storage-offline-first) |
| 06 | Authentication, Security & FCM | Selesai | [`06-...`](06-week-6-authentication-security-fcm) |
| 07 | Clean Architecture | Selesai | [`07-...`](07-week-7-clean-architecture) |
| 08 | Mid Project Review & Code Review | Selesai | [`08-...`](08-week-8-mid-project-review) |
| 09 | AI-assisted Development / Vibe Coding | Selesai | [`09-...`](09-week-9-ai-assisted-development) |
| 10 | AI Feature Integration | Selesai | [`10-...`](10-week-10-ai-feature-integration) |
| 11 | Performance Optimization | Selesai | [`11-...`](11-week-11-performance-optimization) |
| 12 | Testing & Quality Assurance | Selesai | [`12-...`](12-week-12-testing-quality-assurance) |
| 13 | CI/CD & Automation | Selesai | [`13-...`](13-week-13-ci-cd-automation) |
| 14 | Deployment & Monitoring | Selesai | [`14-...`](14-week-14-deployment-monitoring) |
| 15 | Secure Mobile Development | Selesai | [`15-...`](15-week-15-secure-mobile-development) |
| 16 | Final Project Expo | Belum mulai | [`16-...`](16-week-16-final-project-expo) |

## Minggu yang Sudah Selesai

### Minggu 1 — Ekosistem Mobile & Flutter Refresh

- Latihan mandiri Dart: fungsi `hitungLuasPersegiPanjang` dan class `Profil` dengan null safety tanpa operator `!`.
- Aplikasi kartu profil mahasiswa (Aryan Zuda F, NIM 244107020060, TI-3D) dengan `flutter doctor`/`devices` untuk target Chrome.
- Catatan: perbedaan hot reload dan hot restart + refleksi.

Detail: [`01-.../README.md`](01-week-1-mobile-development-ecosystem-flutter-refresh/README.md)

### Minggu 2 — Declarative UI & Responsive Design

- Halaman Academic Overview: header profil (Aryan Zuda F, NIM 244107020060, TI-3D) dan enam kartu informasi (IPK, SKS, Kehadiran, Status, Tugas, Beban SKS).
- Layout responsif: satu kolom di layar sempit, dua kolom di layar lebar (breakpoint 700).
- Light/dark theme lewat `CupertinoSwitch`, dilengkapi label `Semantics`.
- Widget test untuk tampilan responsif (4 test lolos).

Detail: [`02-.../README.md`](02-week-2-declarative-ui-responsive-design/README.md)

### Minggu 3 — Navigation & State Management

- Navigasi multi-halaman dengan GoRouter: `/`, `/produk`, `/stats`, dan rute detail dengan path parameter.
- State management Riverpod: `Notifier` untuk daftar tugas, provider turunan untuk filter (Semua, Aktif, Selesai).
- Penanganan `AsyncValue` untuk kondisi loading, error (tombol Coba lagi), success, dan empty.
- Tujuh test lulus dan `flutter analyze` bersih.

Detail: [`03-.../README.md`](03-week-3-navigation-state-management/README.md)

### Minggu 4 — Networking & REST API

- Klien HTTP terpusat `dio` (base URL, timeout 10 detik, interceptor) dan model `Post`/`Comment` dengan `fromJson` aman null.
- Repository pattern: UI hanya membaca provider, tidak pernah memanggil Dio langsung.
- Empat state UI: loading, error (+ tombol Coba lagi), empty, dan success.
- Pagination infinite scroll 10 item per halaman dengan guard request ganda.
- Halaman detail `/post/:id` dengan GoRouter dan daftar komentar.
- `flutter analyze` bersih dan 12 test lulus (unit, provider palsu, widget).

Detail: [`04-.../README.md`](04-week-4-networking-rest-api/README.md)

### Minggu 5 — Local Storage & Offline-First

- Preferensi tema + terakhir dibuka via `SharedPreferences` (`PrefsRepository`).
- CRUD catatan persisten via SQLite (`NoteRepository` + Riverpod).
- Offline-first: dirty flag + tombol Sync, cache-first read `GET /posts`.
- Toggle `forceOffline` untuk bukti mode pesawat yang deterministik.
- Detail `/note/:id` GoRouter dari repository lokal; `flutter analyze` bersih, 9 test lulus.

Detail: [`05-.../README.md`](05-week-5-local-storage-offline-first/README.md)

### Minggu 6 — Authentication, Security & FCM

- Login mock + guard route GoRouter (`/login`, `/`, `/pengumuman/:id`).
- Token access/refresh di secure storage; Dio refresh sekali saat 401.
- FCM: permission, token lifecycle (`getToken`/`onTokenRefresh` → `POST /devices`), topik `pengumuman-kampus`, handler 3 state + deep link.
- Token UI terpotong (12 karakter); `flutter analyze` bersih, 12 test lulus.

Detail: [`06-.../README.md`](06-week-6-authentication-security-fcm/README.md)

### Minggu 7 — Clean Architecture

- Refactor `campus_notify` ke feature-first: `lib/features/<fitur>/{domain,data,presentation}` + `core/` (failures & format murni Dart).
- Interface repository & `SessionStore` di domain, implementasi di data; use case `Login` dan `GetAnnouncement` untuk aturan bisnis; wiring DI terpusat di provider Riverpod.
- Error seragam `Failure` (sealed) — UI hanya menerima `message`; tiga grep sterilitas nol hasil, `flutter analyze` bersih, 21 test lulus (24 setelah review Minggu 8).

Detail: [`07-.../README.md`](07-week-7-clean-architecture/README.md)

### Minggu 8 — Mid Project Review & Code Review

- Review proyek Minggu 7: audit riwayat Git (semua commit di `main`, 3 pesan ditulis ulang ke format `tipe(scope): ringkasan`).
- Mesin dijadikan gate: migrasi `flutter/material.dart` → `material_ui` (SDK 3.50 deprecated), `dart format` bersih 0 file, analyze bersih, test naik 21 → 24.
- Empat temuan review ditindaklanjuti: push service di jalur produksi, init notifikasi lokal, `onTokenRefresh` tanpa cancel, dan null-assertion/`trim` di domain.
- Dokumentasi keputusan AI-vs-manusia (2 temuan ditolak dengan alasan), template PR, dan `ci.yml`.

Detail: [`08-.../README.md`](08-week-8-mid-project-review/README.md)

### Minggu 9 — AI-assisted Development / Vibe Coding

- Fitur baru dengan AI: pencarian judul pengumuman + empty state di `campus_notify`.
- Filter di use case domain (`SearchAnnouncements`, `trim` + case-insensitive), query di provider Riverpod, UI hanya merender.
- Verifikasi: output awal AI `contains(query)` gagal 4 test (case-sensitive & spasi), halusinasi `contains(ignoreCase: true)` ditolak `dart analyze`, 2 saran lain ditolak beralasan.
- `flutter analyze` bersih, 31 test lulus; prompt + keputusan di `docs/ai-log.md`.

Detail: [`09-.../README.md`](09-week-9-ai-assisted-development/README.md)

### Minggu 10 — AI Feature Integration

- Asisten AI Kampus (chat) di `/asisten-ai`: Gemini REST via Dio, API key di `FlutterSecureStorage`, tidak pernah di-hardcode.
- Privasi di domain (`AskCampusAssistant.sanitizePii`): NIK 16 digit & nomor HP disensor sebelum prompt dikirim; konteks hanya judul/isi pengumuman.
- Fallback lokal deterministik + `MaterialBanner` saat offline/error/API key kosong; cache respons, batas prompt 300 karakter, kuota 20 request/sesi.
- `flutter analyze` bersih, 38 test lulus; prompt dan keputusan di `docs/ai-log.md`.

Detail: [`10-.../README.md`](10-week-10-ai-feature-integration/README.md)

### Minggu 11 — Performance Optimization

- Optimasi `campus_notify` dengan 4 teknik: Riverpod `select` + `Consumer` terbatas (3 halaman), ekstrak widget + `const`, `RepaintBoundary` + `ValueKey` per item, dan cache repository.
- Bukti mekanisme lewat test deterministik: halaman lama membangun ulang `Scaffold` tiap ketikan, versi optimasi tidak — dihitung dari `build()`, bukan dari waktu.
- Pengukuran A/B dua build (baseline pra-optimasi vs optimasi) memakai Playwright + CDP di web Chrome: `nav-list` −3,0%…−8,6% biaya script, `search` +6,2%…+7,5% (2 batch konsisten).
- Hasil jujur: **perbaikan waktu tidak terbukti** — selisih 2–8% berada di dalam noise mesin yang dimuat proses latar ±35% CPU; yang terbukti adalah menyusutnya scope rebuild. Keterbatasan (tanpa emulator → Flame Chart DevTools tidak tersedia) didokumentasikan.
- `flutter analyze` bersih, 44 test lulus; laporan lengkap di `docs/performance-report.md`.

Detail: [`11-.../README.md`](11-week-11-performance-optimization/README.md)

### Minggu 12 — Testing & Quality Assurance

- Menambah 15 test QA baru (11 unit, 4 widget) plus 1 skenario integration test alur login → cari → detail di `campus_notify`; total **59 test unit/widget lulus**.
- Menemukan dan memperbaiki bug nyata lewat test widget: `TextEditingController` dipakai setelah di-dispose pada dialog API key; dialog dijadikan `StatefulWidget` yang memiliki controller sendiri.
- Coverage `flutter test --coverage`: **627/762 baris = 82,3%**; `flutter analyze` bersih dan `dart format` 0 file berubah.
- Integration test sudah ditulis dan lolos analisis, tetapi **belum dapat dieksekusi** karena tidak ada perangkat/emulator Android (Chrome/Edge tidak mendukung integration test); kendala dan perintahnya didokumentasikan jujur.
- Laporan lengkap skenario, bug, coverage, dan temuan belum terselesaikan: `docs/testing-report.md`.

Detail: [`12-.../README.md`](12-week-12-testing-quality-assurance/README.md)

### Minggu 13 — CI/CD & Automation

- Menambah workflow GitHub Actions `flutter-ci.yml`: `permissions: contents: read`, concurrency, format, `flutter analyze --fatal-infos`, `flutter test --coverage`, build APK + AAB, dan upload artefak `android-builds`/`coverage-lcov` (retensi 7 hari).
- Versi kandidat dinaikkan `1.0.0+1` → **`1.1.0+2`** dengan `pubspec.yaml` sebagai satu-satunya sumber versi; tag `v1.1.0` belum dibuat karena tidak ada commit/push.
- Eksekusi ekuivalen lokal berhasil: format 0 perubahan, analyze bersih, **59 test lulus**, coverage 82,3%, APK **50,0 MB** dan AAB **50,0 MB** (SHA-256 dicatat).
- Build Android pertama gagal dan diperbaiki: AGP `9.1.0` → `9.1.1` (minimum Flutter 3.50.3) dan core library desugaring untuk `flutter_local_notifications`.
- Workflow belum dijalankan di GitHub karena instruksi melarang commit/push dan folder app di-ignore; bukti lokal serta risiko signing/secrets didokumentasikan jujur.

Detail: [`13-.../README.md`](13-week-13-ci-cd-automation/README.md)

### Minggu 14 — Deployment & Monitoring

- Menyiapkan kandidat beta `1.1.0+3` dengan AAB dan APK release; build lokal berhasil (AAB 51,5 MiB, APK 50,7 MiB, SHA-256 dicatat) dan metadata `versionCode=3`, `versionName=1.1.0` terverifikasi.
- Telemetry ramah privasi: allowlist event (`screen_view`, `auth_login`, `beta_feedback_sent`), redaksi email/NIK/HP/URL/token, handler error global, adapter Firebase Analytics/Crashlytics, dan halaman demo `/telemetry`.
- Menambah izin `INTERNET` dan menghapus izin Advertising ID (`AD_ID`, `ACCESS_ADSERVICES_*`) dari manifest release; diverifikasi via `aapt`.
- Pemeriksaan final: format 55 file (0 berubah), analyze bersih, **67 test lulus**, coverage **82,4%**.
- Distribusi Play Console/Firebase App Distribution, verifikasi dashboard, dan uji perangkat Android **belum dijalankan** karena layanan/perangkat tidak tersedia; rencana, keputusan menahan ekspansi, dan keterbatasan didokumentasikan.

Detail: [`14-.../README.md`](14-week-14-deployment-monitoring/README.md)

### Minggu 15 — Secure Mobile Development

- Menambahkan kebijakan keamanan terpusat (`SecurityPolicy`, `SecurityInterceptor`, `hardenDio`): validasi email/password/API key, HTTPS + allowlist host + redirect mati + tanpa userinfo, sanitasi rute deep link, serta mekanisme certificate pinning SHA-256 leaf certificate (diisi lewat `--dart-define`; default kosong dan dilaporkan `Terbatas`).
- Hardening Android: `allowBackup=false`, `fullBackupContent=false`, `usesCleartextTraffic=false`, `network_security_config` menolak cleartext, dan `FLAG_SECURE` di `MainActivity` + MethodChannel; API key Gemini dikirim lewat header, bukan URL.
- Menambahkan halaman Pusat Keamanan `/keamanan` beserta tombol di beranda, 18 test keamanan, skrip `security-checks.ps1` dan `verify-artifacts.ps1`.
- Versi naik ke `1.2.0+4`; build release APK/AAB dengan obfuscation + symbols berhasil (APK 47,83 MiB, AAB 48,59 MiB, SHA-256 dicatat, `versionCode=4`), metadata/manifest/izin terverifikasi; format 63 file (0 berubah), analyze bersih, **85 test lulus**, coverage **83,9%**.
- Keterbatasan: pin produksi, uji perangkat `FLAG_SECURE`, backend nyata, dan signing produksi belum tersedia; build masih memakai debug signing key dan dilaporkan jujur.

Detail: [`15-.../README.md`](15-week-15-secure-mobile-development/README.md)

## Cara Menjalankan

1. Cek kesiapan environment:

```
flutter doctor
```

2. Masuk ke direktori proyek minggu yang dituju (contoh minggu 1):

```
cd 01-week-1-mobile-development-ecosystem-flutter-refresh/my_first_app
```

3. Pasang dependensi lalu jalankan:

```
flutter pub get
flutter run -d chrome
```

Referensi:

- Modul Praktikum: Codelabs Pemrograman Mobile JTI Polinema ([https://jti-polinema.github.io/flutter-codelab/](https://jti-polinema.github.io/flutter-codelab/))
- Dokumentasi Flutter ([https://docs.flutter.dev/](https://docs.flutter.dev/)) · Panduan Dart ([https://dart.dev/guides](https://dart.dev/guides)) · Riverpod ([https://riverpod.dev/docs](https://riverpod.dev/docs))
