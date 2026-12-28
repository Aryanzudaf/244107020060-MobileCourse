# Minggu 15 — Secure Mobile Development

Mengeraskan `campus_notify` menjadi versi **`1.2.0+4`** dengan kebijakan
keamanan-input dan transport, mekanisme certificate pinning SHA-256, hardening
manifest Android, proteksi layar `FLAG_SECURE`, halaman **Pusat Keamanan**
(`/keamanan`), test keamanan, serta bukti build release terobfuscasi. Karena
tidak ada perangkat Android/emulator, backend kampus nyata, sertifikat layanan
produksi, maupun keystore rilis, verifikasi dilakukan secara lokal lewat kode,
test, analyzer, build APK/AAB, pemeriksaan manifest/artefak, dan demo web.
Keterbatasan tersebut dicatat eksplisit, bukan diklaim sebagai pengujian
perangkat atau rilis publik.

**Aryan Zuda F · NIM 244107020060 · TI-3D**

## Tujuan

- Menerapkan pertahanan berlapis untuk sesi, data, input, transport, dan
  deep link.
- Menyiapkan certificate pinning yang dapat diaktifkan saat rilis tanpa
  mengarang fingerprint sertifikat.
- Mengunci permukaan platform Android: backup, cleartext, dan screenshot.
- Menyediakan halaman audit keamanan yang menampilkan status nyata.
- Memverifikasi perubahan dengan test, analyzer, build, dan pemeriksaan
  artefak yang dapat diulang.

## Yang diimplementasikan

### 1. Kebijakan keamanan dan validasi input

| Komponen | File | Peran |
| --- | --- | --- |
| Kebijakan murni | `lib/core/security/security_policy.dart` | Validasi email/password/API key, HTTPS + allowlist host, sanitasi rute, parsing pin SHA-256 |
| Hardening Dio | `lib/core/security/network_hardening.dart` | `SecurityInterceptor` + `hardenDio` (HTTPS, allowlist host, tanpa userinfo, redirect mati) |
| Pinning native | `lib/core/security/network_hardening_io.dart` | `IOHttpClientAdapter(validateCertificate: ...)` untuk leaf certificate |
| Stub web | `lib/core/security/network_hardening_stub.dart` | Web memakai TLS browser; tidak ada pin native |
| Proteksi layar | `lib/core/security/screen_protection.dart` | MethodChannel `campus_notify/security` dengan fallback aman |
| Audit runtime | `lib/core/security/security_audit.dart` | Status kontrol untuk Pusat Keamanan |
| API client | `lib/features/auth/data/api_client.dart` | `hardenDio` dipasang pada Dio API kampus |
| Repositori AI | `lib/features/ai_chat/data/ai_chat_repository_impl.dart` | `hardenDio` + API key dikirim lewat header `x-goog-api-key`, bukan query string URL |

Aturan yang ditegakkan:

- Email harus berformat valid (5–254 karakter, ada `@` dan domain bertitik);
  password 6–128 karakter. Validasi berada di use case `Login`, bukan hanya
  widget.
- API key AI menolak whitespace, karakter kontrol, dan panjang >512 karakter;
  disimpan di `FlutterSecureStorage` dan dikirim lewat header agar tidak
  tercatat di URL/log proxy.
- Rute deep link dari payload push disanitasi: hanya `/`, `/pengumuman`,
  `/pengumuman/<id>` (`[A-Za-z0-9_-]{1,64}`), `/asisten-ai`, `/telemetry`, dan
  `/keamanan` yang lolos; query/fragment dibuang; traversal (`..`), `//host`,
  URL absolut, dan rute asing jatuh aman ke `/`.
- Allowlist telemetry ditambah `screen_name: security`; event/parameter di
  luar allowlist tetap dibuang dan PII tetap diredaksi.

### 2. Hardening transport dan certificate pinning

- `SecurityInterceptor` menolak request sebelum menyentuh adapter bila skema
  bukan HTTPS, URL membawa kredensial (`user:pass@host`), atau host di luar
  allowlist. `followRedirects` dimatikan agar token tidak mengikuti redirect.
- `hardenDio` dipasang di dua klien:
  - API kampus: allowlist host dari `baseUrl` (`buildApiClient`).
  - Gemini AI: allowlist `generativelanguage.googleapis.com`.
- Mekanisme pin membandingkan SHA-256 leaf certificate (DER) dengan daftar
  fingerprint yang dinormalisasi. Pin diisi saat build lewat compile-time
  constant:
  - `--dart-define=API_CERT_SHA256=<64-hex>`
  - `--dart-define=AI_CERT_SHA256=<64-hex>`
- **Default pin kosong** karena tidak ada sertifikat layanan nyata yang dapat
  diverifikasi pada sesi ini. Tanpa pin, validasi TLS bawaan sistem tetap
  berjalan dan Pusat Keamanan melaporkan status **Terbatas** — bukan mengklaim
  pin aktif.
- Pin native hanya tersedia di platform `dart:io`; build web memakai TLS
  browser dan stub tanpa pin. Dependency langsung `crypto: ^3.0.7` ditambahkan
  untuk SHA-256.

### 3. Hardening platform Android

| File | Perubahan |
| --- | --- |
| `android/app/src/main/AndroidManifest.xml` | `allowBackup="false"`, `fullBackupContent="false"`, `usesCleartextTraffic="false"`, `networkSecurityConfig="@xml/network_security_config"` |
| `android/app/src/main/res/xml/network_security_config.xml` | `<base-config cleartextTrafficPermitted="false">` dengan trust anchor sistem |
| `android/app/src/main/kotlin/com/aryanzudaf/campus_notify/MainActivity.kt` | Memasang `WindowManager.LayoutParams.FLAG_SECURE` di `onCreate` dan menyediakan channel `enableSecureScreen` |
| `lib/main.dart` | Memanggil `ScreenProtection.enable()` sebelum `runApp` |
| `lib/core/format.dart` | `routeFromMessage` memakai `SecurityPolicy.safeRoute` |

Manifest tetap mempertahankan `INTERNET` untuk API/FCM/AI dan penghapusan izin
Advertising ID (`AD_ID`, `ACCESS_ADSERVICES_*`). `Info.plist` iOS tidak memuat
pengecualian ATS (`NSAllowsArbitraryLoads`/`NSExceptionAllowsInsecureHTTPLoads`).

### 4. Pusat Keamanan (`/keamanan`)

- Halaman `lib/features/security/presentation/pages/security_page.dart`
  menampilkan enam kontrol: penyimpanan token/API key, enkripsi transport,
  certificate pinning, `FLAG_SECURE`, hardening manifest, dan privasi
  log/validasi input.
- Status dihitung dari kondisi nyata (`kIsWeb`, status channel proteksi layar,
  jumlah host yang punya pin) sehingga di web demo tampil **Terbatas** untuk
  penyimpanan, pinning, dan proteksi layar, serta **Aktif** untuk transport,
  manifest, dan privasi.
- Tombol **Jalankan ulang pemeriksaan** meminta ulang `FLAG_SECURE` ke channel
  native. Di test widget, MethodChannel dimock mengembalikan `true` dan kartu
  proteksi layar berubah menjadi **Aktif**.
- Tombol **Pusat Keamanan** ditambahkan di beranda; rute
  `AppRoutes.security = '/keamanan'` terdaftar di GoRouter.

### 5. Versi, build, dan dependensi

- Versi naik dari `1.1.0+3` ke **`1.2.0+4`** (`versionName 1.2.0`,
  `versionCode 4`) karena penambahan fitur keamanan.
- Build release APK/AAB memakai `--obfuscate --split-debug-info=build/symbols`
  dan workaround Windows `--android-project-arg=kotlin.incremental=false`.
  Folder `build/` (termasuk symbols) di-ignore Git dan tidak di-commit.
- Release masih memakai **debug signing key**; artefak ini belum layak
  dipublikasikan ke Play Store.

## Hasil eksekusi lokal

Perintah dijalankan di `07-week-7-clean-architecture/campus_notify` pada
working tree yang sama dengan artefak:

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release --obfuscate --split-debug-info=build/symbols --android-project-arg=kotlin.incremental=false
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --android-project-arg=kotlin.incremental=false
flutter build web --release --no-wasm-dry-run
powershell -ExecutionPolicy Bypass -File docs/security-checks.ps1
powershell -ExecutionPolicy Bypass -File docs/verify-artifacts.ps1
```

| Pemeriksaan | Hasil |
| --- | --- |
| Format | `Formatted 63 files (0 changed) in 0.74 seconds.` |
| Analyze `--fatal-infos` | `No issues found! (ran in 15.7s)` |
| Test | **85 test lulus** (`01:50 +85: All tests passed!`), termasuk **18 test keamanan** baru |
| Coverage | **967/1153 baris = 83,9%** (`coverage/lcov.info`) |
| Scan keamanan | **PASS** — 0 kandidat secret dari 57 file; 7 pemeriksaan manifest/layar PASS; 3 wiring PASS; 0 URL `http://` di `lib/` |
| Build APK | **Berhasil** — `Built build\app\outputs\flutter-apk\app-release.apk (47.8MB)` |
| Build AAB | **Berhasil** — `Built build\app\outputs\bundle\release\app-release.aab (48.6MB)` |
| Build web demo | **Berhasil** — `Built build\web` |
| Verifikasi artefak | **PASS** — metadata, izin, manifest, network config, isi AAB, symbols terverifikasi; signing debug diperingatkan |

> Argumen `--android-project-arg=kotlin.incremental=false` adalah workaround
> Windows karena cache Gradle di drive `C:` sedangkan project di drive `D:`.

### Artefak

| Artefak | Ukuran | SHA-256 |
| --- | ---: | --- |
| `app-release.aab` | 50.948.528 byte (48,59 MiB) | `4FD21F2147EE2E13A7331E608C7459A509CC79181A33CCF76546CD41A33E0600` |
| `app-release.apk` | 50.154.489 byte (47,83 MiB) | `B9E8D8E2B5E4C199A2E7ADE6C6BE4C7134F957E9DD7B84EC06F9D2BFB491E56F` |

Verifikasi artefak:

- Metadata APK: `versionCode=4`, `versionName=1.2.0`, `minSdk 24`,
  `targetSdk 36`.
- Izin: `INTERNET` ada; `AD_ID`/`ACCESS_ADSERVICES_*` tidak ada.
- Manifest APK: `allowBackup=false`, `fullBackupContent=false`,
  `usesCleartextTraffic=false`, dan `networkSecurityConfig` terpasang.
  Resource terkompilasi `res/8G.xml` (nama dipendekkan resource shrinking)
  berisi `cleartextTrafficPermitted=false`.
- AAB memuat `base/manifest/AndroidManifest.xml` dan
  `base/res/xml/network_security_config.xml`.
- Tersedia 3 file symbols obfuscation (`arm`, `arm64`, `x64`) di
  `build/symbols/`.
- Signing APK: `C=US, O=Android, CN=Android Debug` — **debug key**, bukan
  signing produksi.

![Pemeriksaan kualitas](screenshots/01-quality-gates.png)

![Pemindaian keamanan](screenshots/02-security-scan.png)

![Test keamanan](screenshots/03-security-tests.png)

![Build release](screenshots/06-release-build.png)

![Verifikasi artefak](screenshots/07-artifact-verification.png)

### Demonstrasi UI web

Bukti UI diambil dari build web release yang dijalankan pada mode
`?demo=home` dan dikendalikan Chrome headless (Playwright). Pada web demo,
penyimpanan sesi memakai memori proses, pin native tidak tersedia, dan
`FLAG_SECURE` hanya ada di Android — karena itu Pusat Keamanan menampilkan
status **Terbatas** untuk ketiga kontrol tersebut.

![Tombol Pusat Keamanan di beranda](screenshots/04-home-security-button.png)

![Halaman Pusat Keamanan](screenshots/05-security-center.png)

## Pemetaan keamanan dan keterbatasan

Kontrol dipetakan ke kategori OWASP MASVS v2 di
[`docs/masvs-audit.md`](docs/masvs-audit.md), analisis ancaman dan sisa risiko
di [`docs/threat-model.md`](docs/threat-model.md), rincian bukti di
[`docs/security-audit.md`](docs/security-audit.md), dan catatan penggunaan AI
di [`docs/ai-log-review.md`](docs/ai-log-review.md).

| Area | Status lokal | Keterbatasan / sisa risiko |
| --- | --- | --- |
| Validasi input & rute | Teruji unit/widget | Backend nyata belum diuji; validasi server tetap wajib |
| HTTPS + allowlist + redirect mati | Teruji dengan adapter Dio stub | Endpoint kampus nyata belum diuji; web memakai TLS browser |
| Certificate pinning | Mekanisme teruji dengan vektor SHA-256 | **Pin produksi belum diisi**; default kosong dan dilaporkan Terbatas |
| `FLAG_SECURE` | Kode + build + mock channel | **Belum diuji di perangkat**; tidak berlaku di web |
| Manifest hardening | Terverifikasi di sumber, APK, dan AAB | `dataExtractionRules` Android 12+ belum ditambahkan; perangkat belum diuji |
| Build terobfuscasi | APK/AAB + symbols berhasil dibuat | Obfuscation Dart bukan enkripsi; library native masih memuat peringatan DWARF; signing masih debug |
| Privasi log | Allowlist + redaksi + test | Dashboard Firebase tidak tersedia; pola baru perlu ditinjau manual |
| Anti-root/anti-tamper/biometrik | Tidak diimplementasikan | Di luar cakupan yang dapat diverifikasi tanpa perangkat; dicatat sebagai sisa risiko |
| Pemindaian CVE/OSV/MobSF | Belum dijalankan | Perlu ditambahkan ke CI/tindak lanjut |

### Catatan build

Percobaan build AAB pertama gagal karena `flutter test` dijalankan paralel:
test meregenerasi `GeneratedPluginRegistrant.java` dengan plugin dev
`integration_test`, sedangkan classpath release tidak memuat plugin tersebut
(`package dev.flutter.plugins.integration_test does not exist`). Build AAB
dijalankan ulang secara berurutan setelah test selesai dan berhasil. Jangan
menjalankan test/build Flutter secara bersamaan.

## Cara menjalankan

```powershell
# Semua pemeriksaan lokal (dari root repo)
powershell -ExecutionPolicy Bypass -File 15-week-15-secure-mobile-development/docs/security-checks.ps1

# Hanya test
cd 07-week-7-clean-architecture/campus_notify
flutter test

# Mode demo web dengan sesi login palsu
flutter run -d web-server --web-port 8080
# buka http://localhost:8080/?demo=home lalu tekan "Pusat Keamanan"

# Build release terobfuscasi (contoh; isi fingerprint asli saat tersedia)
flutter build apk --release --obfuscate --split-debug-info=build/symbols `
  --android-project-arg=kotlin.incremental=false
# opsional saat sertifikat layanan sudah tersedia:
# --dart-define=API_CERT_SHA256=<64-hex-sha256-der-leaf>
# --dart-define=AI_CERT_SHA256=<64-hex-sha256-der-leaf>
```

Untuk verifikasi artefak setelah build, jalankan
`15-week-15-secure-mobile-development/docs/verify-artifacts.ps1` (membutuhkan
`aapt` dan `apksigner` di `C:\Android\build-tools\36.0.0`). Screenshot web
dibuat dengan Playwright dari `build/web`; skrip screenshot tidak disertakan
dalam repo.

## Isi folder

```text
15-week-15-secure-mobile-development/
├── README.md
├── android/
│   └── app/src/main/
│       ├── AndroidManifest.xml
│       ├── kotlin/com/aryanzudaf/campus_notify/MainActivity.kt
│       └── res/xml/network_security_config.xml
├── docs/
│   ├── ai-log-review.md        # penggunaan AI + keputusan + verifikasi
│   ├── masvs-audit.md          # pemetaan OWASP MASVS v2 + kesimpulan
│   ├── security-audit.md       # hasil aktual, temuan, dan bukti
│   ├── security-checks.ps1     # secret scan + manifest + wiring
│   ├── threat-model.md         # aset, aktor, ancaman, mitigasi, sisa risiko
│   └── verify-artifacts.ps1    # verifikasi APK/AAB via aapt & apksigner
├── lib/                        # salinan kode final aplikasi
├── test/                       # salinan test final (termasuk security_test.dart)
├── integration_test/
└── screenshots/                # bukti nyata lokal (7 gambar PNG)
```

## Refleksi

- **Ancaman apa yang paling relevan untuk aplikasi kampus ini?** Intersepsi
  token saat transit, deep link push yang membawa rute asing, kebocoran API key
  lewat URL/log, screenshot data akademik, dan ekstraksi token lewat backup.
  Mitigasi utamanya ada di transport (HTTPS, allowlist, redirect mati, opsi
  pin), validasi input/rute, secure storage, manifest, dan `FLAG_SECURE`.
- **Bukti apa yang belum dapat diambil dan apa dampaknya?** Pin produksi belum
  dapat diisi tanpa sertifikat layanan nyata; `FLAG_SECURE` belum dapat
  dibuktikan tanpa perangkat; backend/auth nyata belum tersedia; signing masih
  debug. Karena itu status keseluruhan adalah "terverifikasi lokal", belum
  layak publikasi.
- **Apa yang harus disiapkan sebelum rilis publik?** Upload keystore dan
  secrets CI, fingerprint pin untuk host nyata (dengan rencana rotasi), uji
  perangkat/emulator untuk `FLAG_SECURE` dan secure storage, uji backend nyata,
  `dataExtractionRules` Android 12+, pemindaian CVE/MobSF, serta review ulang
  redaksi telemetry.
