# Penggunaan AI dan Verifikasi — Minggu 15

## 1. Prinsip

AI dipakai sebagai asisten untuk meninjau kode, mengusulkan kontrol keamanan,
dan menyusun test. Tidak ada secret nyata, token, atau data pribadi yang
dimasukkan ke prompt. Semua rekomendasi harus dibuktikan dengan kode yang
dapat dibaca, test, analyzer, build, dan pemeriksaan manifest/artefak.

## 2. Ringkasan prompt dan keputusan

| Area | Saran/analisis AI | Keputusan saya | Verifikasi |
| --- | --- | --- | --- |
| Transport | Wajib HTTPS, allowlist host, matikan redirect agar token tidak terbawa | Diterima; dibuat `SecurityInterceptor` + `hardenDio` | Unit test HTTP/host/userinfo ditolak; `followRedirects=false` diuji |
| Certificate pinning | Pin leaf certificate via SHA-256 | Diterima sebagai mekanisme; **pin nyata tidak dikarang** | `CertificatePinningPolicy` diuji dengan SHA-256("abc"); `IOHttpClientAdapter.validateCertificate` dipakai; default pin kosong dan dilaporkan "Terbatas" |
| Deep link | Payload FCM tidak boleh mempercayai path mentah | Diterima; `SecurityPolicy.safeRoute` allowlist rute + ID | Test traversal, URL absolut, `//host`, query/fragment |
| Input | Validasi email/password/API key di domain/data, bukan hanya widget | Diterima; `Login` dan `AiChatRepositoryImpl.saveApiKey` memakai `SecurityPolicy` | Test lama + test baru lulus |
| Layar | Blokir screenshot/rekaman layar | Diterima; `FLAG_SECURE` di `MainActivity` + channel | Build APK berhasil; status native diuji lewat mock channel; belum diuji di perangkat |
| Backup | Cegah token ikut Auto Backup | Diterima; `allowBackup=false`, `fullBackupContent=false` | Script scan + `aapt dump xmltree`/manifest build |
| Cleartext | Tolak HTTP di level platform | Diterima; `usesCleartextTraffic=false` + `network_security_config` | Script scan + verifikasi APK |
| Obfuscation | Build release dengan `--obfuscate --split-debug-info` | Diterima; mapping disimpan di `build/symbols` (gitignored) | Log build + file mapping |
| Secret scan | Pola API key/private key/token | Diterima; `docs/security-checks.ps1` | Hasil scan 0 kandidat pada 57 file |
| Root/jailbreak detection | Tambah package deteksi root | **Ditolak untuk sesi ini** | Tidak ada perangkat untuk memverifikasi; dicatat sebagai sisa risiko |
| Biometric lock | Tambah local auth | **Ditolak** | Di luar cakupan dan tidak dapat diuji tanpa perangkat |
| Cleartext demo | Izinkan HTTP untuk memudahkan demo | **Ditolak** | Bertentangan dengan kontrol transport; demo memakai HTTPS/mock adapter |
| Klaim uji perangkat | Tulis "sudah diuji di Android" | **Ditolak** | Tidak ada perangkat/emulator; laporan hanya memuat bukti nyata yang ada |

## 3. Verifikasi yang dijalankan

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release --obfuscate --split-debug-info=build/symbols `
  --android-project-arg=kotlin.incremental=false
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols `
  --android-project-arg=kotlin.incremental=false
powershell -ExecutionPolicy Bypass -File docs/security-checks.ps1
```

Hasil aktual dicatat di `docs/security-audit.md` dan README. Log mentah
berada di folder sementara sesi (tidak di-commit) dan diringkas menjadi
screenshot di `screenshots/`.

## 4. Catatan kejujuran

- Pin sertifikat belum diisi karena tidak ada sertifikat layanan nyata yang
  dapat diverifikasi; halaman keamanan menampilkan status **Terbatas**, bukan
  mengklaim aktif.
- `FLAG_SECURE` belum diuji pada perangkat fisik; verifikasi hanya pada level
  kode, build Android, dan mock channel di widget test.
- Tidak ada klaim bahwa aplikasi sudah aman untuk publikasi; signing key masih
  debug dan uji perangkat belum dilakukan.
- Build AAB pertama gagal karena `flutter test` berjalan paralel dan
  meregenerasi `GeneratedPluginRegistrant.java` dengan plugin dev
  `integration_test`; build ulang secara berurutan berhasil (`161.7s` Gradle).
