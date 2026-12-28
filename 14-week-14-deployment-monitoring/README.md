# Minggu 14 — Deployment & Monitoring

Menyiapkan kandidat rilis beta **`campus_notify` `1.1.0+3`** dengan Android App
Bundle (AAB) dan APK, menambahkan telemetry yang menghormati privasi
(allowlist event, redaksi error, handler global, adapter Firebase
Analytics/Crashlytics), dan menyiapkan rencana pengujian beta. Karena tidak
tersedia Play Console, project Firebase, dan perangkat Android, distribusi beta
**belum dijalankan**; laporan ini menyajikan eksekusi lokal nyata, demonstrasi
alternatif, dan keterbatasannya secara jujur.

**Aryan Zuda F · NIM 244107020060 · TI-3D**

## Tujuan

- Menjelaskan alur kandidat rilis hingga pengujian beta.
- Menyiapkan versi aplikasi dan AAB untuk pengujian internal.
- Mengonfigurasi Crashlytics dan Analytics untuk pengujian (siap pakai; belum
  terverifikasi tanpa project Firebase).
- Meninjau sinyal rilis dan menentukan tindak lanjut berdasarkan bukti.
- Menggunakan AI secara bertanggung jawab saat menganalisis log.

## Yang diimplementasikan

### 1. Kandidat rilis dan versioning

| Sebelum | Kandidat beta | Alasan |
| --- | --- | --- |
| `1.1.0+2` | **`1.1.0+3`** | Build number naik untuk setiap unggahan baru; `versionName` tetap |

`pubspec.yaml` tetap menjadi satu-satunya sumber versi. Kandidat dibangun dari
working tree yang belum di-commit di atas commit `bedd07b`; detail di
[`docs/release-report.md`](docs/release-report.md).

### 2. Telemetry dengan privasi sebagai default

| Komponen | File | Peran |
| --- | --- | --- |
| Kontrak + lokal | `lib/core/telemetry/telemetry_service.dart` | Allowlist event, redaksi PII, buffer memori maksimal 100 record |
| Provider | `lib/core/telemetry/telemetry_providers.dart` | Default `LocalTelemetryService`; di-override di composition root |
| Adapter Firebase | `lib/core/telemetry/firebase_telemetry_service.dart` | Meneruskan event/error yang sudah aman ke Analytics/Crashlytics; gagal kirim ditangkap |
| Handler global | `lib/core/telemetry/telemetry_error_handlers.dart` | `FlutterError.onError` + `PlatformDispatcher.onError` → fatal |
| Halaman demo | `lib/features/telemetry/presentation/pages/telemetry_page.dart` | `/telemetry`: lihat event, simulasi error tersamarkan, kirim umpan balik beta |

Event yang diizinkan:

| Event | Parameter | Tujuan |
| --- | --- | --- |
| `screen_view` | `screen_name` (enum layar) | Pemakaian layar oleh tester |
| `auth_login` | `result` (`success`/`failure`) | Keberhasilan alur masuk |
| `beta_feedback_sent` | `screen_name` (`home`/`announcement_list`/`ai_chat`) | Fokus peninjauan tester tanpa teks bebas |

Prinsip keamanan data:

- Event/parameter di luar allowlist dibuang sebelum disimpan atau dikirim.
- Email, NIK, nomor HP, URL, Bearer token, `password=...`, token panjang
  disamarkan (`[email]`, `[nik]`, `[phone]`, `[url]`, `[redacted]`).
- Crashlytics menerima `StateError(<ringkasan tersamarkan>)`, bukan exception
  mentah; `context` disimpan sebagai custom key yang sudah disamarkan.
- Mode demo (`?demo=...`) selalu memakai telemetry lokal dan tidak mengirim data.
- Isi chat, kata kunci pencarian, token FCM, API key, dan teks bebas tidak
  pernah dicatat.

Detail taksonomi dan langkah aktivasi Firebase ada di
[`docs/telemetry-plan.md`](docs/telemetry-plan.md).

### 3. Kesiapan rilis

- `android/app/src/main/AndroidManifest.xml` kini memiliki izin
  `android.permission.INTERNET` agar build release dapat memanggil API, FCM,
  Firebase, dan Asisten AI.
- Izin Advertising ID (`AD_ID`, `ACCESS_ADSERVICES_*`) yang dibawa Firebase
  Analytics dihapus lewat manifest merger karena aplikasi tidak memakai iklan.
- `pubspec.yaml` menambahkan `firebase_analytics` dan `firebase_crashlytics`
  (selain `firebase_core`/`firebase_messaging` yang sudah ada).
- Error global dipasang di `main()` setelah `WidgetsFlutterBinding` dan
  `Firebase.initializeApp` (bila berhasil).
- Build release masih memakai **debug signing key**; rilis publik belum siap.

## Hasil eksekusi lokal

Perintah dijalankan di `07-week-7-clean-architecture/campus_notify`:

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage
flutter build appbundle --release --android-project-arg=kotlin.incremental=false
flutter build apk --release --android-project-arg=kotlin.incremental=false
```

| Pemeriksaan | Hasil |
| --- | --- |
| Format | `Formatted 55 files (0 changed) in 0.74 seconds.` |
| Analyze `--fatal-infos` | `No issues found! (ran in 21.0s)` |
| Test | **67 test lulus** (`02:30 +67: All tests passed!`) |
| Coverage | **82,4%** (`798/969` baris dari `coverage/lcov.info`) |
| Build AAB | **Berhasil** — `Built build\app\outputs\bundle\release\app-release.aab (51.5MB)` |
| Build APK | **Berhasil** — `Built build\app\outputs\flutter-apk\app-release.apk (50.7MB)` |

> Argumen `--android-project-arg=kotlin.incremental=false` adalah workaround
> Windows karena cache Gradle berada di drive `C:` sedangkan project di drive
> `D:`; CI Linux tidak memerlukannya.

### Artefak

| Artefak | Ukuran | SHA-256 |
| --- | ---: | --- |
| `app-release.aab` | 54.002.241 byte (51,50 MiB) | `8A0CD8BD2DD5033501DF04F2E807E0F90AF70F88FDBC772787BD26D577AE35DA` |
| `app-release.apk` | 53.168.261 byte (50,70 MiB) | `2A0C8FA5B2FC2E6F0463BB956C65538B8D6BCFF2B080C3FCE63B71E4B9790BFE` |

Metadata APK: versionCode **3**, versionName **1.1.0**, `minSdk 24`,
`targetSdk 36`; izin `android.permission.INTERNET` terverifikasi dan izin
Advertising ID (`AD_ID`/`ACCESS_ADSERVICES_*`) tidak ada di APK. Artefak
berada di folder `build/` yang di-ignore Git dan tidak di-commit.

![Pemeriksaan kualitas](screenshots/01-quality-gates.png)

![Build release](screenshots/04-release-build.png)

![Verifikasi artefak](screenshots/05-artifact-integrity.png)

### Demonstrasi monitoring lokal

Halaman `/telemetry` pada mode demo menampilkan event yang tercatat, tombol
simulasi error non-fatal yang memuat data sintetis sensitif (lalu tampil
tersamarkan), dan dialog umpan balik beta. Ini adalah demonstrasi alternatif
karena dashboard Firebase belum dapat diakses.

Bukti UI diambil dari build web `flutter build web --release --no-wasm-dry-run`
yang dijalankan pada mode `?demo=home#/telemetry` dan dikendalikan Chrome
headless (Playwright):

![Halaman Telemetri Lokal dengan error tersamarkan](screenshots/02-telemetry-page.png)

![Dialog umpan balik beta](screenshots/03-beta-feedback.png)

![Event beta_feedback_sent tercatat setelah dialog](screenshots/03b-feedback-sent.png)

## Status distribusi beta dan Firebase

| Item | Status |
| --- | --- |
| Versi + AAB + `build-info.txt` | **Selesai lokal** |
| Play Console Internal testing | **Belum** — tidak ada akses Play Console |
| Firebase App Distribution | **Belum** — tidak ada project Firebase |
| Uji perangkat Android | **Belum** — tidak ada perangkat/emulator |
| Analytics/Crashlytics dashboard | **Belum terverifikasi** — tidak ada `google-services.json` |

Rencana distribusi, daftar uji perangkat, format laporan bug, dan kriteria
keputusan lanjut/tahan ada di [`docs/beta-test-plan.md`](docs/beta-test-plan.md).
Catatan penggunaan AI untuk analisis log ada di
[`docs/ai-log-review.md`](docs/ai-log-review.md).

## Risiko dan tindak lanjut

1. **Debug signing key** — belum layak Play Store; perlu upload keystore dan
   secrets CI.
2. **Firebase belum terkonfigurasi** — adapter sudah ada tetapi belum diuji ke
   layanan nyata; event/crash belum masuk dashboard.
3. **Belum ada bukti perangkat/distribusi** — alur utama baru diverifikasi
   lewat test otomatis dan UI mode demo.
4. **Perubahan belum di-commit** — CI GitHub belum berjalan untuk kandidat
   `1.1.0+3`.
5. **Peringatan Gradle** — plugin Firebase menerapkan KGP dan batas versi
   AGP/Kotlin Flutter akan berubah; perlu upgrade terjadwal.
6. **Ukuran APK/AAB besar** (±50 MB) — pertimbangkan distribusi AAB/App Bundle
   dan optimasi aset.

## Cara menjalankan

```powershell
# Semua pemeriksaan + build beta lokal
powershell -ExecutionPolicy Bypass -File 14-week-14-deployment-monitoring/docs/run-beta-build.ps1

# Hanya test
cd 07-week-7-clean-architecture/campus_notify
flutter test

# Mode demo aplikasi (web) dengan sesi login palsu
flutter run -d web-server --web-port 8080
# buka http://localhost:8080/?demo=home lalu tekan "Telemetri Lokal"
```

## Isi folder

```text
14-week-14-deployment-monitoring/
├── README.md
├── docs/
│   ├── ai-log-review.md       # penggunaan AI + verifikasi
│   ├── beta-test-plan.md      # distribusi, daftar uji, kriteria keputusan
│   ├── release-report.md      # bukti kandidat, temuan, keputusan
│   ├── run-beta-build.ps1     # skrip pemeriksaan + build lokal
│   └── telemetry-plan.md      # taksonomi event, privasi, aktivasi Firebase
├── lib/                       # salinan kode final
├── test/                      # salinan test final
├── integration_test/
└── screenshots/               # bukti nyata lokal
```

## Refleksi

- **Bukti apa yang diperlukan sebelum memperluas distribusi beta?** Kandidat
  dengan versi/commit jelas, seluruh pemeriksaan CI hijau, checksum AAB,
  konfirmasi unggah ke track internal, hasil uji alur utama pada perangkat,
  dashboard yang menunjukkan versi benar untuk event/error, tidak ada data
  pribadi di laporan, crash-free sessions memenuhi ambang, dan signing rilis
  yang aman.
- **Bagaimana memutuskan menahan atau melanjutkan?** Gunakan kriteria di
  `beta-test-plan.md`: tahan bila ada crash startup/login, kehilangan data,
  kebocoran PII, atau alur utama gagal; tahan sementara bila crash-free
  sessions < 98%; lanjut bila tidak ada blocker, crash-free ≥ 99%, dan semua
  alur utama lulus. Keputusan saat ini **menahan distribusi** karena prasyarat
  keamanan dan bukti perangkat/dashboard belum tersedia.
- **Data apa yang tidak perlu dikirim ke monitoring?** Email/kredensial, isi
  chat dan pertanyaan AI, kata kunci pencarian, isi pengumuman, token FCM,
  API key, NIK/nomor HP, ID perangkat, lokasi, dan teks bebas umpan balik.
