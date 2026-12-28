# Minggu 13 — CI/CD & Automation

Pipeline GitHub Actions untuk `campus_notify`: memeriksa format, menjalankan
analisis statis dan 59 test, lalu membangun **APK** dan **AAB** release sebagai
artefak. Versi kandidat dinaikkan ke **`1.1.0+2`**. Karena pekerjaan ini tidak
melakukan commit/push, pipeline diverifikasi lewat **eksekusi ekuivalen lokal**
dan keterbatasannya dicatat jujur.

**Aryan Zuda F · NIM 244107020060 · TI-3D**

## Tujuan

- Membuat alur CI yang konsisten: commit/PR → cek kualitas → test → build.
- Menyimpan APK/AAB sebagai artefak yang dapat ditinjau dan diverifikasi.
- Menggunakan versioning yang jelas dan satu sumber kebenaran.
- Memahami batasan secret, signing, dan deployment.
- Menemukan masalah build Android yang tidak tertangkap test unit/widget.

## Workflow

File: `.github/workflows/flutter-ci.yml` pada project Flutter.
Salinan portofolio: [`docs/flutter-ci.yml`](docs/flutter-ci.yml).

```yaml
on:
  push:
    branches: [main]
    tags: ['v*']
  pull_request:
    branches: [main]
  workflow_dispatch:

permissions:
  contents: read

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true
```

Urutan langkah:

1. `actions/checkout@v4`
2. `actions/setup-java@v4` — Temurin Java 17
3. `subosito/flutter-action@v2` — Flutter 3.50.3, cache aktif
4. `flutter pub get`
5. Tulis `build-info.txt` (commit, ref, event, run ID, versi, Flutter)
6. `dart format --output=none --set-exit-if-changed lib test integration_test`
7. `flutter analyze --fatal-infos`
8. `flutter test --coverage`
9. Upload `coverage-lcov`
10. `flutter build apk --release`
11. `flutter build appbundle --release`
12. Upload `android-builds` berisi APK, AAB, dan `build-info.txt`

Artefak disimpan 7 hari dan dapat diunduh dari tab **Actions**. Workflow hanya
membangun artefak; **belum** mengunggah ke Play Store.

## Versioning

| Sebelum | Sesudah | Alasan |
| --- | --- | --- |
| `1.0.0+1` | **`1.1.0+2`** | Fitur kompatibel bertambah (pencarian, asisten AI, optimasi, perbaikan QA) → minor; build number naik untuk kandidat unggahan berikutnya |

`pubspec.yaml` menjadi satu-satunya sumber versi. Workflow tidak menimpa
`versionName`/`versionCode`, sehingga APK/AAB konsisten dengan source. Tag
`v1.1.0` disarankan setelah CI hijau, tetapi **belum dibuat** karena tidak ada
commit/push/tag pada sesi ini. Aturan lengkap: [`docs/versioning.md`](docs/versioning.md).

## Hasil eksekusi lokal

Karena workflow tidak dapat dijalankan di GitHub tanpa commit/push, perintah
yang sama dijalankan lokal pada Windows:

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release --android-project-arg=kotlin.incremental=false
flutter build appbundle --release --android-project-arg=kotlin.incremental=false
```

| Pemeriksaan | Hasil |
| --- | --- |
| Dependency | `Got dependencies!` |
| Format | 49 file, **0 berubah** |
| Analyze `--fatal-infos` | **No issues found!** |
| Test + coverage | **59 test lulus**, 627/762 baris = **82,3%** |
| Build APK | **Berhasil**, `app-release.apk` (50,0 MB) |
| Build AAB | **Berhasil**, `app-release.aab` (50,0 MB) |

![Quality gate CI](screenshots/01-quality-gate.png)

![Test dan coverage](screenshots/02-test-59-lulus.png)

![Build APK dan AAB](screenshots/03-build-apk-aab.png)

## Artefak

| Artefak | Ukuran | SHA-256 |
| --- | ---: | --- |
| `app-release.apk` | 52.439.623 byte | `75BF49F210C1309040DFA6D6087C051CC50699A9DF7F13AF46AF46213C43CFEE` |
| `app-release.aab` | 52.402.116 byte | `DAB13B7BDE3E9C48273CA4AD48EB52A95A8173E661FDC4D5424F42F2FDB449DA` |

Metadata APK: `versionCode='2'`, `versionName='1.1.0'`, `minSdk=24`,
`targetSdk=36`, `compileSdk=36`. Artefak biner tidak dimasukkan ke repository;
di CI keduanya diunggah sebagai `android-builds`.

![Verifikasi artefak](screenshots/04-artifact-integrity.png)

## Temuan build yang diperbaiki

Test dan analyze sudah hijau, tetapi build Android release gagal dua kali:

1. **AGP 9.1.0 < minimum Flutter 3.50.3 (9.1.1).**
   Diperbaiki di `android/settings.gradle.kts` menjadi AGP `9.1.1`.
2. **`flutter_local_notifications` membutuhkan core library desugaring.**
   Diperbaiki di `android/app/build.gradle.kts`:
   `isCoreLibraryDesugaringEnabled = true`, `multiDexEnabled = true`, dan
   `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")`.
3. **Cache incremental Kotlin gagal di Windows** karena pub cache di drive `C:`
   dan project di drive `D:`. Build lokal memakai
   `--android-project-arg=kotlin.incremental=false`; CI Ubuntu tidak memerlukannya.

Build masih memberi peringatan bahwa AGP 9.1.1/Kotlin 2.4.10 akan segera tidak
didukung (minimum berikutnya AGP 9.3.1/Kotlin 2.4.20) dan `firebase_core` masih
menerapkan KGP. Ini dicatat sebagai tindak lanjut.

## Risiko yang belum ditangani

1. **Release masih memakai debug signing key** — belum layak Play Store.
   Upload keystore harus disimpan di GitHub Actions Secrets dan hanya dipakai
   pada job rilis bertag dengan approval.
2. **Belum ada deployment ke Play Store** — pipeline ini continuous delivery
   artefak, bukan deployment otomatis.
3. **Workflow belum berjalan di GitHub** — tidak ada commit/push, dan folder
   `campus_notify` di-ignore pada repo portfolio. Bukti yang ada adalah
   eksekusi ekuivalen lokal, bukan klaim run GitHub.
4. **`--dart-define` bukan secret** — nilainya dapat diekstrak dari aplikasi.
   Jangan pernah memakai mekanisme ini untuk password/token.
5. **`google-services.json` tidak ada** — Firebase/FCM belum terkonfigurasi
   untuk build rilis.
6. **Manifest utama belum memiliki izin `INTERNET`** pada artefak Minggu 13 —
   sudah ditambahkan pada Minggu 14; build beta perlu diverifikasi ulang.
7. **Aksi pihak ketiga belum dipin ke SHA penuh** — risiko supply chain;
   mitigasi: pin SHA + Dependabot.
8. **APK universal ±50 MB, retensi artefak 7 hari** — pertimbangkan split ABI
   dan penyimpanan rilis jangka panjang.
9. **CI belum menjalankan integration test/security scan** — masih perlu uji
   perangkat dan pemeriksaan keamanan manual/otomatis.

Detail lengkap ada di [`docs/build-report.md`](docs/build-report.md).

## Isi folder

```text
13-week-13-ci-cd-automation/
├── README.md
├── docs/
│   ├── build-report.md        # pipeline, hasil, artefak, risiko
│   ├── flutter-ci.yml         # salinan workflow
│   ├── run-local-ci.ps1       # ekuivalen lokal untuk Windows
│   └── versioning.md          # versi, tag, signing
├── lib/                       # salinan kode final
├── test/                      # salinan test final
├── integration_test/
├── screenshots/               # 4 bukti eksekusi lokal
└── ...
```

## Cara menjalankan

Workflow di GitHub:

1. Jadikan `campus_notify` repo standalone atau sesuaikan `.gitignore` portfolio.
2. Commit workflow lalu push ke `main` (atau buka pull request).
3. Buka tab **Actions** → **Flutter CI** → pilih run.
4. Unduh artefak `android-builds` dan cocokkan SHA-256.

Lokal (Windows):

```powershell
powershell -ExecutionPolicy Bypass -File 13-week-13-ci-cd-automation/docs/run-local-ci.ps1
```

## Refleksi

- **Yang tertangkap otomatis sebelum merge:** format, lint level info, 59 test
  regresi, serta kegagalan build Android (AGP dan desugaring) yang tidak
  terlihat dari test unit/widget.
- **Informasi untuk menyelidiki build gagal:** commit SHA, versi Flutter/Dart,
  Java, AGP/Kotlin/Gradle, dependency pemicu, log Gradle lengkap, path/ukuran
  artefak, dan SHA-256. `build-info.txt` mengikat artefak ke source dan run.
- **Yang masih perlu manual sebelum rilis:** signing key dan Play Console,
  pengecekan manifest/izin, uji perangkat fisik, konfigurasi Firebase, review
  privasi/keamanan, serta verifikasi checksum artefak yang diunduh.
