# Audit Keamanan — Minggu 15

Seluruh angka dan keluaran di dokumen ini berasal dari eksekusi lokal pada
working tree `campus_notify` versi `1.2.0+4` (commit dasar `bedd07b`, belum
di-commit). Tidak ada klaim pengujian perangkat fisik, backend nyata, Firebase,
Play Console, atau pin sertifikat produksi.

## 1. Ringkasan pemeriksaan

| Pemeriksaan | Perintah | Hasil |
| --- | --- | --- |
| Dependency | `flutter pub get` | `Got dependencies!`; `crypto 3.0.7` ditambahkan sebagai dependency langsung |
| Format | `dart format --output=none --set-exit-if-changed lib test integration_test` | `Formatted 63 files (0 changed) in 0.74 seconds.` |
| Analisis statis | `flutter analyze --fatal-infos` | `No issues found! (ran in 15.7s)` |
| Test total | `flutter test --coverage` | **85 test lulus** (`01:50 +85: All tests passed!`) |
| Test keamanan | `flutter test test/security_test.dart` | **18 test lulus** (`00:18 +18: All tests passed!`) |
| Coverage | `coverage/lcov.info` | **967/1153 baris = 83,9%** |
| Scan keamanan | `powershell -ExecutionPolicy Bypass -File docs/security-checks.ps1` | **PASS** — 0 secret pada 57 file, 7 pemeriksaan manifest/layar PASS, 3 wiring PASS, 0 URL `http://` di `lib/` |
| Build APK | `flutter build apk --release --obfuscate --split-debug-info=build/symbols --android-project-arg=kotlin.incremental=false` | Berhasil — `50.154.489 byte` (47,83 MiB), build final `52.3s` Gradle (build awal lebih lama) |
| Build AAB | `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --android-project-arg=kotlin.incremental=false` | Berhasil — `50.948.528 byte` (48,59 MiB), `161.7s` Gradle |
| Build web demo | `flutter build web --release --no-wasm-dry-run` | Berhasil — `Built build\web`, `131.4s` |
| Verifikasi artefak | `powershell -ExecutionPolicy Bypass -File docs/verify-artifacts.ps1` | **PASS** — metadata, izin, manifest, network config, isi AAB, symbols terverifikasi; peringatan signing debug |

## 2. Artefak

| Artefak | Ukuran | SHA-256 |
| --- | ---: | --- |
| `build/app/outputs/bundle/release/app-release.aab` | 50.948.528 byte (48,59 MiB) | `4FD21F2147EE2E13A7331E608C7459A509CC79181A33CCF76546CD41A33E0600` |
| `build/app/outputs/flutter-apk/app-release.apk` | 50.154.489 byte (47,83 MiB) | `B9E8D8E2B5E4C199A2E7ADE6C6BE4C7134F957E9DD7B84EC06F9D2BFB491E56F` |

Metadata APK (`aapt dump badging`):

```text
package: name='com.aryanzudaf.campus_notify' versionCode='4' versionName='1.2.0'
sdkVersion:'24'
targetSdkVersion:'36'
application-label:'campus_notify'
```

Verifikasi APK dan AAB:

- Izin APK: `INTERNET` ada; `AD_ID`, `ACCESS_ADSERVICES_AD_ID`, dan
  `ACCESS_ADSERVICES_ATTRIBUTION` tidak ada.
- Manifest APK: `allowBackup=false`, `fullBackupContent=false`,
  `usesCleartextTraffic=false`, dan `networkSecurityConfig` mengarah ke resource
  `xml/network_security_config`. Resource terkompilasi (`res/8G.xml`, nama
  dipendekkan resource shrinking) berisi `cleartextTrafficPermitted=false`.
- AAB memuat `base/manifest/AndroidManifest.xml` dan
  `base/res/xml/network_security_config.xml`.
- Obfuscation Dart menghasilkan 3 file symbols di `build/symbols/`
  (`arm` 2.469.128 byte, `arm64` 2.899.760 byte, `x64` 2.900.120 byte).
  Folder `build/` dan symbols di-ignore Git.
- Signing APK: `C=US, O=Android, CN=Android Debug`
  (SHA-256 `84e318d9ae97eb460215de585184c1578cfbcf89240f9b15bd775ca9ad8e2c27`).
  Ini **debug signing key**, belum layak Play Store.

## 3. Pemetaan kontrol ke kode

| Kontrol | Lokasi | Bukti |
| --- | --- | --- |
| Validasi email/password | `lib/core/security/security_policy.dart`, `lib/features/auth/domain/usecases/login.dart` | Unit test batas panjang/format email/password |
| Validasi API key | `lib/core/security/security_policy.dart`, `lib/features/ai_chat/data/ai_chat_repository_impl.dart` | Test menolak whitespace, karakter kontrol, panjang >512 |
| API key tidak di URL | `lib/features/ai_chat/data/ai_chat_repository_impl.dart` | Test header `x-goog-api-key`, query string kosong |
| Sanitasi rute deep link | `lib/core/format.dart`, `lib/core/security/security_policy.dart` | Test traversal, URL absolut, `//host`, query/fragment, rute asing |
| HTTPS + allowlist + tanpa userinfo | `lib/core/security/network_hardening.dart` | Test menolak HTTP/host asing/userinfo sebelum adapter dipanggil |
| Redirect dimatikan | `lib/core/security/network_hardening.dart`, `lib/features/auth/data/api_client.dart` | Test `followRedirects == false` |
| Certificate pinning SHA-256 | `lib/core/security/network_hardening_io.dart`, `lib/core/security/security_policy.dart` | Test SHA-256(`"abc"`), parsing pin; adapter native memakai `IOHttpClientAdapter(validateCertificate: ...)` |
| Pin default aman | `lib/core/security/security_policy.dart` | Default kosong; audit menampilkan `Terbatas`, bukan `Aktif` palsu |
| FLAG_SECURE | `android/app/src/main/kotlin/com/aryanzudaf/campus_notify/MainActivity.kt`, `lib/core/security/screen_protection.dart`, `lib/main.dart` | Pemeriksaan kode/build; mock channel widget test; belum uji perangkat |
| Manifest backup/cleartext | `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/xml/network_security_config.xml` | `security-checks.ps1`, `verify-artifacts.ps1` |
| Pusat Keamanan | `lib/features/security/presentation/pages/security_page.dart`, `lib/core/security/security_audit.dart` | Widget test + screenshot web demo |
| Privasi telemetry | `lib/core/telemetry/telemetry_service.dart` | Allowlist `screen_name: security`, test telemetry lama tetap lulus |

## 4. Temuan dan catatan jujur

| Temuan | Bukti | Tindakan |
| --- | --- | --- |
| Build AAB pertama gagal saat `flutter test` berjalan paralel | `GeneratedPluginRegistrant.java` di-regenerate test dengan plugin dev `integration_test`, sedangkan classpath release tidak memuatnya (`package dev.flutter.plugins.integration_test does not exist`) | Build AAB dijalankan ulang **berurutan** setelah test selesai; berhasil (`Built ... 48.6MB`). Jangan jalankan test/build Flutter bersamaan |
| Pin sertifikat produksi belum tersedia | Tidak ada sertifikat/backend nyata pada sesi ini | Mekanisme diuji dengan vektor SHA-256; default pin kosong, Pusat Keamanan menandai `Terbatas` |
| `FLAG_SECURE` belum diuji di perangkat | Tidak ada perangkat/emulator Android | Verifikasi hanya kode, build release, dan mock MethodChannel di widget test |
| Release masih debug signing | `apksigner verify --print-certs`: `CN=Android Debug` | Blocker publikasi; perlu upload keystore + secrets CI |
| Library native masih memuat peringatan DWARF | Log build: `The generated ELF library contains unobfuscated DWARF debugging information` | Obfuscation Dart bukan enkripsi; dicatat sebagai sisa risiko. Symbols debug disimpan lokal di `build/symbols` |
| Resource APK dipendekkan | `networkSecurityConfig` menunjuk resource terkompilasi `res/8G.xml` | Isi diverifikasi lewat `aapt dump xmltree`; AAB tetap memuat path asli `base/res/xml/network_security_config.xml` |
| Belum ada pemindaian CVE/OSV atau MobSF | Tidak dijalankan pada sesi ini | Dicatat sebagai tindak lanjut; `flutter pub get` melaporkan 47 paket punya versi lebih baru yang tidak kompatibel dengan constraint |
| Deteksi root/jailbreak & biometrik tidak dibuat | Di luar cakupan yang dapat diverifikasi tanpa perangkat | Dicatat sebagai sisa risiko di `threat-model.md` dan `masvs-audit.md` |

## 5. Bukti visual

- `screenshots/01-quality-gates.png` — pub get, format, analyze, 85 test, coverage.
- `screenshots/02-security-scan.png` — secret scan, manifest, wiring, cleartext.
- `screenshots/03-security-tests.png` — 18 test keamanan.
- `screenshots/04-home-security-button.png` — tombol masuk Pusat Keamanan.
- `screenshots/05-security-center.png` — Pusat Keamanan pada web demo.
- `screenshots/06-release-build.png` — build APK/AAB terobfuscasi + web.
- `screenshots/07-artifact-verification.png` — hash, metadata, izin, manifest,
  network config, symbols, signing.
