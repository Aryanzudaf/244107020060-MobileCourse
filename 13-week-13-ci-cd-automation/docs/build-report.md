# Laporan CI/CD — Minggu 13

Dokumen ini mencatat pipeline, versi kandidat, hasil eksekusi ekuivalen lokal,
artefak, serta risiko yang belum ditangani untuk `campus_notify`.

## 1. Ringkasan

| Item | Nilai |
| --- | --- |
| Project | `07-week-7-clean-architecture/campus_notify` |
| Workflow | `.github/workflows/flutter-ci.yml` |
| Event | `push` ke `main`/tag `v*`, `pull_request` ke `main`, `workflow_dispatch` |
| Permission | `contents: read` |
| Concurrency | `Flutter CI-<ref>`, `cancel-in-progress: true` |
| Versi kandidat | **`1.1.0+2`** (sebelumnya `1.0.0+1`) |
| Pemeriksaan | format, `flutter analyze --fatal-infos`, `flutter test --coverage` |
| Build | APK release + AAB release |
| Artefak CI | `android-builds` (APK, AAB, `build-info.txt`) dan `coverage-lcov`, retensi 7 hari |
| Status GitHub Actions | **Belum dijalankan di GitHub** — tidak ada commit/push; dieksekusi lewat ekuivalen lokal |
| Commit dasar | `bedd07b23c461820bcd2d2f2194f4b65f2101d62` (`bedd07b commit week 7`) |

Workflow memakai Flutter **3.50.3**, Java **17**, dan `actions/checkout@v4`,
`actions/setup-java@v4`, `subosito/flutter-action@v2`,
`actions/upload-artifact@v4`.

## 2. Alur pipeline

| Urutan | Langkah | Perilaku bila gagal |
| ---: | --- | --- |
| 1 | `flutter pub get` | Job berhenti, dependency tidak lengkap |
| 2 | Tulis `build-info.txt` (commit, ref, event, run ID, versi, Flutter) | Job berhenti |
| 3 | `dart format --output=none --set-exit-if-changed lib test integration_test` | Job gagal; **tidak** auto-commit |
| 4 | `flutter analyze --fatal-infos` | Info/warning lint dianggap gagal |
| 5 | `flutter test --coverage` | Test gagal menghentikan build |
| 6 | Upload `coverage/lcov.info` sebagai `coverage-lcov` | Job gagal bila file tidak ada |
| 7 | `flutter build apk --release` | Tidak ada APK, job gagal |
| 8 | `flutter build appbundle --release` | Tidak ada AAB, job gagal |
| 9 | Upload `android-builds` (APK + AAB + metadata) | `if-no-files-found: error` |

Keputusan desain:

- **Format tidak memperbaiki otomatis.** Pipeline hanya memeriksa; developer
  yang menjalankan `dart format` dan meninjau diff.
- **`--fatal-infos`** membuat temuan level info tidak tersembunyi.
- **Build setelah test**, sehingga artefak tidak dibuat dari kode yang gagal.
- **Permission minimum** `contents: read`; tidak ada kebutuhan menulis repo.
- **Tanpa secret** di workflow ini. Tidak ada keystore, token, atau password.
- **Versioning satu sumber** di `pubspec.yaml`; workflow tidak menimpa
  `--build-name`/`--build-number`.
- **Concurrency** membatalkan run lama pada ref yang sama agar tidak menumpuk.

## 3. Versioning

| Sebelum | Sesudah | Jenis kenaikan |
| --- | --- | --- |
| `1.0.0+1` | **`1.1.0+2`** | Minor + build number |

Alasan: sejak `1.0.0`, aplikasi mendapat fitur kompatibel (pencarian Minggu 9,
asisten AI Minggu 10, optimasi performa Minggu 11, perbaikan kualitas Minggu
12), sehingga `1.1.0` tepat. Build number `2` menandai kandidat unggahan
berikutnya. Detail aturan dan rencana tag ada di
[`versioning.md`](versioning.md).

Tag `v1.1.0` **belum dibuat** karena pekerjaan ini tidak melakukan
commit/push/tag. Tag sebaiknya dibuat hanya setelah CI pada commit kandidat
hijau.

## 4. Eksekusi ekuivalen lokal

Lingkungan:

- Windows, Flutter 3.50.3 (Dart 3.14.3), Android SDK `C:\Android`,
  build-tools 36.0.0, Java 22 lokal.
- CI menetapkan Java 17; build lokal memakai Java 22 karena itu JDK yang
  terpasang. Perbedaan versi JDK belum diuji ulang di runner.

Perintah yang dijalankan (lihat juga
[`run-local-ci.ps1`](run-local-ci.ps1)):

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release --android-project-arg=kotlin.incremental=false
flutter build appbundle --release --android-project-arg=kotlin.incremental=false
```

Hasil:

| Langkah | Hasil |
| --- | --- |
| `flutter pub get` | `Got dependencies!` |
| Format | `Formatted 49 files (0 changed) in 1.22 seconds.` |
| Analyze | `No issues found! (ran in 20.3s)` |
| Test + coverage | `01:39 +59: All tests passed!`; 627/762 baris = 82,3% |
| Build APK | `Built build\app\outputs\flutter-apk\app-release.apk (50.0MB)` |
| Build AAB | `Built build\app\outputs\bundle\release\app-release.aab (50.0MB)` |

Argumen `--android-project-arg=kotlin.incremental=false` hanya workaround
Windows: pub cache berada di drive `C:` sedangkan project di drive `D:`,
sehingga cache incremental Kotlin gagal ditutup. Workflow CI di Ubuntu tidak
memakai argumen tersebut.

## 5. Artefak

| Artefak | Path lokal | Ukuran | SHA-256 |
| --- | --- | ---: | --- |
| APK | `build/app/outputs/flutter-apk/app-release.apk` | 52.439.623 byte (50,01 MiB) | `75BF49F210C1309040DFA6D6087C051CC50699A9DF7F13AF46AF46213C43CFEE` |
| AAB | `build/app/outputs/bundle/release/app-release.aab` | 52.402.116 byte (49,97 MiB) | `DAB13B7BDE3E9C48273CA4AD48EB52A95A8173E661FDC4D5424F42F2FDB449DA` |

Metadata APK dari `aapt dump badging`:

```text
package: name='com.aryanzudaf.campus_notify' versionCode='2' versionName='1.1.0'
sdkVersion:'24'
targetSdkVersion:'36'
compileSdkVersion='36'
application-label:'campus_notify'
```

`build-info.txt` hasil eksekusi lokal:

```text
commit=bedd07b23c461820bcd2d2f2194f4b65f2101d62
ref=main
event=local
run_id=local
version=1.1.0+2
flutter=3.50.3
```

Artefak biner **tidak dimasukkan ke repository** (ukuran besar dan build
ulang deterministik dari source). Di GitHub Actions, file yang sama diunggah
sebagai artefak `android-builds` dan dapat diunduh dari tab Actions selama 7
hari.

## 6. Temuan build dan perbaikan

Build Android release pertama gagal meski `analyze` dan 59 test lulus. Ini
membuktikan nilai pipeline build terpisah dari test unit/widget.

| Temuan | Gejala | Perbaikan |
| --- | --- | --- |
| AGP terlalu lama | `AGP 9.1.0 is lower than Flutter's minimum supported version 9.1.1` | `android/settings.gradle.kts`: AGP `9.1.0` → `9.1.1` |
| Core library desugaring belum aktif | `:flutter_local_notifications requires core library desugaring` saat `checkReleaseAarMetadata` | `android/app/build.gradle.kts`: `isCoreLibraryDesugaringEnabled = true`, `multiDexEnabled = true`, dependency `com.android.tools:desugar_jdk_libs:2.1.4` |
| Cache incremental Kotlin gagal di Windows | `Could not close incremental caches ... different roots` karena cache di `C:` dan build di `D:` | Build lokal memakai `--android-project-arg=kotlin.incremental=false`; CI Linux tidak terpengaruh |

Setelah perbaikan, APK dan AAB berhasil dibangun. Build masih mengeluarkan
peringatan bahwa AGP 9.1.1 dan Kotlin 2.4.10 akan segera tidak didukung
(minimum berikutnya AGP 9.3.1, Kotlin 2.4.20), serta `firebase_core` masih
menerapkan KGP. Ini dicatat sebagai tindak lanjut, bukan diabaikan.

## 7. Risiko keamanan dan kesiapan rilis

| Risiko | Dampak | Status / mitigasi |
| --- | --- | --- |
| Release masih ditandatangani **debug key** | Tidak bisa dipublikasikan ke Play; sidik jari tidak stabil | Buat upload keystore; simpan di GitHub Secrets; hanya job rilis bertag dengan environment approval |
| Belum ada deployment ke Play Store | Pipeline hanya membangun artefak (continuous delivery), bukan deployment | Tambahkan job terpisah dengan izin dan secret terbatas jika diperlukan |
| `--dart-define` bukan tempat secret | Nilai dapat diekstrak dari aplikasi klien | Hanya untuk konfigurasi publik; jangan pernah kirim password/token |
| Workflow belum berjalan di GitHub | Belum ada bukti run/artefak dari runner GitHub | Commit/push project sebagai repo standalone atau sesuaikan ignore; jalankan workflow, unduh artefak, catat run URL |
| `campus_notify` di-ignore pada repo portfolio | Workflow di folder project tidak ikut ter-push ke repo portfolio | Simpan salinan di `docs/flutter-ci.yml`; untuk CI nyata, project perlu repo sendiri atau di-unignore |
| Aksi pihak ketiga belum dipin ke commit SHA | Risiko supply chain pada `@v4`/`@v2` | Pin ke SHA penuh dan aktifkan Dependabot |
| `google-services.json` tidak ada | Firebase/FCM tidak terkonfigurasi pada build rilis | Sediakan konfigurasi lewat secret/CI khusus; jangan commit file konfigurasi produksi |
| Manifest utama belum punya `INTERNET` | Fitur jaringan (Dio/Gemini) tidak dapat berjalan di build release | Diperbaiki pada Minggu 14 (izin `INTERNET` ditambahkan ke manifest utama); artefak Minggu 13 dibangun sebelum perbaikan |
| APK universal ±50 MB | Ukuran unduhan besar | Pertimbangkan `--split-per-abi` atau App Bundle untuk distribusi |
| Retensi artefak 7 hari | Artefak rilis hilang dari Actions | Simpan checksum dan salinan rilis di storage rilis jangka panjang |
| Belum ada integration test/security scan di CI | Alur perangkat dan kerentanan belum otomatis diperiksa | Tambahkan emulator/instrumented test dan secret/dependency scanning |

## 8. Keterbatasan bukti GitHub Actions

Workflow **belum dijalankan melalui push atau pull request** karena instruksi
kerja melarang commit/push tanpa permintaan eksplisit. Folder
`07-week-7-clean-architecture/campus_notify/` juga di-ignore Git pada repo
portfolio ini, sehingga workflow tidak akan ikut ter-checkout di runner
portfolio.

Konsekuensinya:

- Tidak ada URL run GitHub Actions, nomor run, atau artefak yang diunduh dari
  GitHub pada laporan ini.
- Yang disediakan adalah workflow yang tervalidasi YAML-nya, salinan di
  `docs/flutter-ci.yml`, dan **eksekusi ekuivalen lokal** dengan perintah yang
  sama (kecuali workaround Windows).
- Untuk melanjutkan: jadikan `campus_notify` repo standalone (atau ubah
  ignore), commit workflow, push ke `main`, lalu buka tab Actions. Setelah run
  hijau, unduh `android-builds`, cocokkan SHA-256, dan catat URL run pada
  laporan.

## 9. Refleksi

- **Masalah yang tertangkap otomatis sebelum merge:** file yang belum
  diformat, lint level info, 59 test regresi, serta kegagalan build Android
  yang tidak terlihat dari `flutter test` (AGP terlalu lama dan desugaring
  `flutter_local_notifications`).
- **Informasi untuk menyelidiki build gagal:** commit SHA, versi Flutter/Dart,
  versi Java, AGP/Kotlin/Gradle, dependency yang memicu error, log Gradle
  lengkap, path artefak, ukuran, dan SHA-256. `build-info.txt` mengikat
  artefak ke source dan run.
- **Yang masih perlu persetujuan/manual sebelum rilis:** signing key dan
  konfigurasi Play Console, pengecekan izin dan manifest release, pengujian
  pada perangkat fisik, konfigurasi Firebase, review privasi/keamanan, serta
  verifikasi checksum artefak yang diunduh.

## 10. Cara mengulang

Workflow: commit/push project ke GitHub, buka tab **Actions**, pilih
**Flutter CI**, lalu jalankan atau tunggu trigger. Artefak ada di bagian
**Artifacts** pada run.

Lokal (Windows):

```powershell
powershell -ExecutionPolicy Bypass -File 13-week-13-ci-cd-automation/docs/run-local-ci.ps1
```

atau jalankan perintah pada bagian 4 dari folder
`07-week-7-clean-architecture/campus_notify`.
