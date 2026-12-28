# Laporan Rilis Beta — Minggu 14

Dokumen ini mencatat kandidat rilis beta `campus_notify`, hasil pemeriksaan,
artefak, status distribusi/pengujian, temuan, keputusan, dan langkah
berikutnya. Semua angka berasal dari eksekusi lokal nyata; tidak ada dashboard
Firebase, Play Console, atau hasil perangkat yang dikarang.

## 1. Ringkasan kandidat

| Item | Nilai |
| --- | --- |
| Aplikasi | `campus_notify` (`com.aryanzudaf.campus_notify`) |
| Versi | **`1.1.0+3`** (`versionName 1.1.0`, `versionCode 3`) |
| Versi sebelumnya | `1.1.0+2` (Minggu 13) |
| Alasan kenaikan build | Kandidat unggahan baru untuk pengujian beta; `versionName` tetap |
| Commit dasar | `bedd07b23c461820bcd2d2f2194f4b65f2101d62` (`bedd07b commit week 7`) |
| Status working tree | **Dirty** — seluruh perubahan Minggu 14 belum di-commit (sesuai instruksi kerja) |
| Waktu build lokal | `2026-12-21 02:26–02:27` (waktu lokal mesin) |
| Artefak | `app-release.aab` (Play internal) dan `app-release.apk` (distribusi privat/uji) |
| Signing | **Debug signing key** — belum layak publikasi |
| Distribusi beta | **Tidak dijalankan** (tidak ada Play Console/Firebase project/perangkat) |
| Verifikasi dashboard | **Tidak dijalankan** (tidak ada project Firebase) |
| Pengujian perangkat | **Tidak dijalankan** (tidak ada perangkat Android) |

## 2. Perubahan pada Minggu 14

| Area | Perubahan |
| --- | --- |
| Versi | `pubspec.yaml`: `1.1.0+2` → `1.1.0+3` |
| Telemetry | `lib/core/telemetry/telemetry_service.dart`: kontrak + penyimpanan lokal + allowlist + redaksi |
| Adapter Firebase | `lib/core/telemetry/firebase_telemetry_service.dart`: Analytics + Crashlytics dengan data tersamarkan |
| Handler global | `lib/core/telemetry/telemetry_error_handlers.dart`: `FlutterError.onError` + `PlatformDispatcher.onError` |
| Halaman demo | `lib/features/telemetry/presentation/pages/telemetry_page.dart` di `/telemetry` |
| Feature signal | `screen_view` di login/beranda/daftar/AI/telemetry; `auth_login` sukses/gagal; `beta_feedback_sent` |
| Dependency | `firebase_analytics 12.6.1`, `firebase_crashlytics 5.4.1` (`firebase_core` naik ke `4.15.2`) |
| Manifest | `android/app/src/main/AndroidManifest.xml`: izin `android.permission.INTERNET` ditambahkan |
| Test | `test/telemetry_test.dart` baru (allowlist, redaksi, handler global, alur login, adapter, widget halaman) |

## 3. Pemeriksaan kualitas

Dijalankan dari `07-week-7-clean-architecture/campus_notify` pada working tree
yang sama dengan artefak:

| Langkah | Perintah | Hasil |
| --- | --- | --- |
| Dependency | `flutter pub get` | `Got dependencies!` |
| Format | `dart format --output=none --set-exit-if-changed lib test integration_test` | `Formatted 55 files (0 changed) in 0.74 seconds.` |
| Analisis | `flutter analyze --fatal-infos` | `No issues found! (ran in 21.0s)` |
| Test | `flutter test --coverage` | **67 test lulus** (`02:30 +67: All tests passed!`) |
| Coverage | `coverage/lcov.info` | **798/969 baris = 82,4%** |

Dijalankan ulang setelah seluruh perubahan kode/test selesai (lihat log dan
screenshot). Perintah format memakai target `lib test integration_test`.

## 4. Artefak

| Artefak | Path lokal (gitignored) | Ukuran | SHA-256 |
| --- | --- | ---: | --- |
| AAB | `build/app/outputs/bundle/release/app-release.aab` | 54.002.241 byte (51,50 MiB) | `8A0CD8BD2DD5033501DF04F2E807E0F90AF70F88FDBC772787BD26D577AE35DA` |
| APK | `build/app/outputs/flutter-apk/app-release.apk` | 53.168.261 byte (50,70 MiB) | `2A0C8FA5B2FC2E6F0463BB956C65538B8D6BCFF2B080C3FCE63B71E4B9790BFE` |

Metadata APK (`aapt dump badging`):

```text
package: name='com.aryanzudaf.campus_notify' versionCode='3' versionName='1.1.0' platformBuildVersionName='16' platformBuildVersionCode='36' compileSdkVersion='36' compileSdkVersionCodename='16'
sdkVersion:'24'
targetSdkVersion:'36'
application-label:'campus_notify'
```

Metadata build lokal `build-info.txt`:

```text
commit=bedd07b23c461820bcd2d2f2194f4b65f2101d62
ref=main
event=local-beta-candidate
version=1.1.0+3
working_tree_dirty=true
flutter=3.50.3
```

Izin manifest APK (`aapt dump permissions`):

```text
package: com.aryanzudaf.campus_notify
uses-permission: name='android.permission.INTERNET'
uses-permission: name='android.permission.ACCESS_NETWORK_STATE'
uses-permission: name='android.permission.WAKE_LOCK'
uses-permission: name='android.permission.POST_NOTIFICATIONS'
uses-permission: name='android.permission.VIBRATE'
uses-permission: name='com.google.android.c2dm.permission.RECEIVE'
uses-permission: name='com.google.android.finsky.permission.BIND_GET_INSTALL_REFERRER_SERVICE'
permission: com.aryanzudaf.campus_notify.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION
uses-permission: name='com.aryanzudaf.campus_notify.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
```

Verifikasi privasi: `AD_ID`, `ACCESS_ADSERVICES_AD_ID`, dan
`ACCESS_ADSERVICES_ATTRIBUTION` **tidak ada** pada APK final setelah dihapus
lewat manifest merger. `INTERNET` ada. `POST_NOTIFICATIONS` dan `RECEIVE`
dibutuhkan notifikasi FCM; `ACCESS_NETWORK_STATE`/`WAKE_LOCK` dibawa library
Firebase.

Artefak biner tidak di-commit ke repository. Untuk distribusi nyata, unggah
AAB ke Play Console Internal testing atau APK ke Firebase App Distribution
sesuai `docs/beta-test-plan.md`.

## 5. Status distribusi dan pengujian beta

| Aktivitas | Status | Bukti / alasan |
| --- | --- | --- |
| Kandidat versi + AAB + `build-info.txt` | **Selesai lokal** | Tabel artefak di atas |
| Unggah ke Play Console Internal testing | **Belum** | Tidak ada akses Play Console |
| Firebase App Distribution | **Belum** | Tidak ada project Firebase/aplikasi terdaftar |
| Instalasi dan uji alur pada perangkat | **Belum** | Tidak ada perangkat Android/emulator yang dapat menjalankan build ini |
| Verifikasi event Analytics di dashboard | **Belum** | `google-services.json`/project Firebase tidak tersedia |
| Verifikasi error Crashlytics di dashboard | **Belum** | Sama seperti di atas |

Yang **sudah** dilakukan sebagai demonstrasi alternatif yang jujur:

- Telemetry lokal di memori (`LocalTelemetryService`) dengan allowlist dan
  redaksi, dapat dibuka di `/telemetry` pada mode demo. Bukti UI:
  `screenshots/02-telemetry-page.png` (event + error tersamarkan),
  `screenshots/03-beta-feedback.png` (dialog), dan
  `screenshots/03b-feedback-sent.png` (`beta_feedback_sent` tercatat).
- Widget test halaman Telemetri Lokal dan unit test kebijakan privasi.
- Adapter Firebase sudah dikompilasi ke dalam build, tetapi belum terverifikasi
  mengirim data ke Firebase nyata.
- Build AAB dan APK release berhasil dibuat dan diverifikasi checksum serta
  metadata-nya.

## 6. Temuan

| Temuan | Bukti | Dampak | Tindakan |
| --- | --- | --- | --- |
| Manifest utama belum punya izin `INTERNET` | Manifest Minggu 13 hanya punya izin di `debug`/`profile` | Build release tidak dapat memanggil API/FCM/AI/Firebase | Ditambahkan ke `android/app/src/main/AndroidManifest.xml`, diverifikasi dengan `aapt dump permissions` |
| Getter `FirebaseAnalytics.instance` melempar `FirebaseException` sinkron saat Firebase belum siap | Log test awal: `[core/no-app] No Firebase App '[DEFAULT]' has been created` | Tanpa penanganan, aplikasi bisa crash saat mencatat event | Akses instance dibungkus `try/catch`; test adapter lulus |
| Mengirim exception mentah berisiko membocorkan PII ke Crashlytics | Pesan error sintetis memuat email/password/HP/NIK/URL | Kebocoran data pribadi di layanan monitoring | Ringkasan + context di-redact; Crashlytics menerima `StateError(<ringkasan>)`; diuji di `telemetry_test.dart` |
| Firebase Analytics membawa izin Advertising ID | `aapt dump permissions` build awal memuat `AD_ID`, `ACCESS_ADSERVICES_AD_ID`, `ACCESS_ADSERVICES_ATTRIBUTION` | Identifier iklan tidak diperlukan aplikasi kampus dan menambah risiko privasi | Dihapus via `tools:node="remove"` di manifest; build ulang dan verifikasi `aapt` |
| Firebase belum terkonfigurasi | Tidak ada `google-services.json`/project | Analytics/Crashlytics belum aktif di build nyata | Dicatat sebagai prasyarat beta; langkah aktivasi ada di `telemetry-plan.md` |
| Release masih debug signing | `android/app/build.gradle.kts` memakai `signingConfigs.getByName("debug")` | Tidak dapat dipublikasikan/dipercaya untuk beta eksternal | Tahan distribusi; siapkan upload keystore + secrets sebelum rilis |
| Belum ada perangkat/fisik/distribusi | Lingkungan hanya Windows tanpa perangkat Android | Tidak ada bukti instalasi/perangkat | Tetap jujur di laporan; jalankan `beta-test-plan.md` saat perangkat tersedia |
| Build menambah dependency Firebase | Waktu build lokal lebih lama; peringatan KGP untuk plugin Firebase | Build CI perlu dipantau | Catat sebagai tindak lanjut; pin versi, pantau peringatan Flutter |

## 7. Keputusan

**Tahan distribusi beta di luar lingkaran internal sampai prasyarat berikut
terpenuhi:**

1. Build dengan **upload key/keystore produksi** (bukan debug key) dan signing
   config yang aman; keystore hanya di secrets CI, tidak di repo.
2. Project Firebase + `google-services.json` (tidak di-commit) dan verifikasi
   nyata event Analytics serta error Crashlytics pada perangkat uji.
3. AAB/APK diunggah ke track Internal testing / App Distribution dan diuji
   pada perangkat dengan daftar `beta-test-plan.md`.
4. Verifikasi tidak ada data pribadi pada laporan yang masuk dashboard.
5. CI berjalan dan hijau pada commit kandidat (saat ini perubahan belum
   di-commit, sehingga belum ada run GitHub Actions untuk kandidat ini).

Alasan keputusan: syarat minimum keamanan dan bukti pengujian nyata belum
terpenuhi; melanjutkan distribusi hanya berdasarkan test lokal akan
melebih-lebihkan kesiapan rilis. Versi `1.1.0+3` tetap berguna sebagai
kandidat build internal yang reproducible.

## 8. Langkah berikutnya

1. Commit perubahan Minggu 14 (dilakukan pengguna secara eksplisit), jalankan
   workflow CI, dan pastikan hijau.
2. Siapkan keystore upload, `key.properties` lokal/CI secrets, dan signing
   release; jangan commit secret.
3. Buat project Firebase, daftarkan aplikasi Android, jalankan
   `flutterfire configure`, aktifkan Crashlytics + Analytics.
4. Build ulang `--release`, distribusikan ke track Internal testing/Firebase
   App Distribution, dan jalankan daftar uji perangkat.
5. Tunggu pemrosesan dashboard, cocokkan versi `1.1.0 (3)`, periksa event
   `screen_view`/`beta_feedback_sent` dan issue Crashlytics yang tersamarkan.
6. Isi hasil nyata (tanggal, tautan/ID rilis, daftar perangkat, crash-free
   sessions, jumlah issue, keputusan lanjut/tahan) pada laporan ini sebelum
   memperluas beta. Naikkan build number untuk unggahan berikutnya.

## 9. Batasan bukti

- Tidak ada URL Play Console, undangan tester, ID rilis App Distribution,
  screenshot dashboard, atau hasil perangkat karena layanan/perangkat tersebut
  tidak tersedia pada sesi ini.
- Screenshot yang dilampirkan adalah keluaran nyata dari test/build lokal dan
  UI mode demo yang dijalankan dari source yang sama, bukan tangkapan layar
  layanan eksternal.
