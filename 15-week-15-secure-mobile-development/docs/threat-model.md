# Threat Model — Minggu 15 (Secure Mobile Development)

## 1. Ruang lingkup

Model ancaman mencakup aplikasi `campus_notify` versi `1.2.0+4` pada build
Android release dan build web mode demo. Backend kampus, Firebase, dan Gemini
hanya digambarkan sebagai layanan eksternal yang dikontrak aplikasi karena
tidak tersedia lingkungan nyata pada sesi ini.

## 2. Aset yang dilindungi

| Aset | Lokasi | Dampak bila bocor/diubah |
| --- | --- | --- |
| Access token & refresh token | `flutter_secure_storage` (Keychain/Keystore); memori pada demo | Pengambilalihan sesi pengguna |
| Gemini API key | `flutter_secure_storage` | Penyalahgunaan kuota/biaya API |
| Isi percakapan AI & pengumuman | Memori proses + UI | Kebocoran data pribadi/akademik |
| Token FCM | State push, hanya preview 12 karakter di UI | Pengiriman notifikasi palsu/penargetan perangkat |
| Log/telemetry | Memori lokal; adapter Firebase hanya bila dikonfigurasi | Kebocoran PII lewat crash/event |
| Artefak AAB/APK | Folder `build/` lokal | Distribusi build yang dimodifikasi |

## 3. Aktor ancaman

- Penyerang jaringan (Wi-Fi publik, MITM, DNS/redirect).
- Penyerang dengan akses fisik singkat ke perangkat (screenshot, recents,
  backup, clipboard).
- Aplikasi/tool lain di perangkat yang mencoba membaca penyimpanan atau
  menangkap layar.
- Penyerang input/rekayasa sosial (deep link FCM berbahaya, prompt/URL asing).
- Penyerang supply chain (dependency/plugin, secret yang tidak sengaja masuk
  repositori).
- Tester beta yang tidak sengaja membagikan data sensitif lewat laporan.

## 4. Batas kepercayaan

```text
UI Flutter  --(route tervalidasi)-->  GoRouter
   |                                      |
   | provider                            rute dikenal saja
   v
Domain/use case  --(validasi email/password/API key)-->  Data layer
   |                                                      |
   | secure storage (Keychain/Keystore)                   | Dio + SecurityInterceptor
   v                                                      v
Token/API key lokal                              HTTPS + allowlist host
                                                  + pin SHA-256 (bila dikonfigurasi)
                                                         |
                                                         v
                                               API kampus / Gemini
```

## 5. Analisis ancaman dan mitigasi

| # | Ancaman | Vektor | Mitigasi yang diterapkan | Sisa risiko |
| --- | --- | --- | --- | --- |
| T1 | Intersepsi data saat transit | HTTP/cleartext atau host palsu | `SecurityInterceptor` menolak non-HTTPS, host di luar allowlist, URL ber-userinfo; `followRedirects=false`; manifest `usesCleartextTraffic=false` + `network_security_config` | CA perangkat yang dikompromikan tetap dapat menjadi MITM bila pin belum diisi |
| T2 | MITM dengan sertifikat tidak sah | Sertifikat palsu dari CA berbahaya | Validasi TLS bawaan + mekanisme pin SHA-256 leaf certificate di `IOHttpClientAdapter`; pin diisi lewat `--dart-define=API_CERT_SHA256` / `AI_CERT_SHA256` | **Pin produksi belum dikonfigurasi** (tidak ada sertifikat layanan nyata pada sesi ini) sehingga default masih trust store sistem |
| T3 | Screenshot/rekaman layar data sensitif | Screen capture, recent apps | `FLAG_SECURE` dipasang di `MainActivity.onCreate` dan channel `campus_notify/security`; halaman Pusat Keamanan memverifikasi status | Tidak berlaku di web; belum diuji pada perangkat fisik |
| T4 | Ekstraksi token/API key dari cadangan | Android Auto Backup/adb backup | `android:allowBackup="false"`, `android:fullBackupContent="false"`, token/API key di secure storage | Perangkat yang sudah di-root dapat melewati enkripsi Keystore |
| T5 | Kebocoran PII lewat log/crash | Exception mentah, nilai API key di URL/log | Allowlist event, redaksi email/NIK/HP/URL/token/password, error Crashlytics disamarkan, `tokenPreview()` | Pesan baru di luar pola redaksi perlu ditinjau manual |
| T6 | Deep link berbahaya | Payload FCM `route` berisi path/URL asing | `SecurityPolicy.safeRoute` hanya mengizinkan rute dikenal dan ID `[A-Za-z0-9_-]{1,64}`; query/fragment dibuang | Rute valid yang diikuti pengguna tetap membuka halaman tersebut |
| T7 | Input berbahaya/format salah | Email, password, API key, prompt AI | Validasi email/password/API key di domain/data; prompt dipotong 300 karakter dan PII disensor sebelum dikirim | Validasi server tetap wajib; backend nyata belum diuji |
| T8 | Reverse engineering/secret di repo | APK tidak diobfuscate, hardcoded key | Build release dengan `--obfuscate --split-debug-info=build/symbols`; API key tidak ada di source, diisi pengguna lewat secure storage; script pemindaian secret | Obfuscation bukan enkripsi; simbol debug tersimpan lokal di `build/symbols` dan tidak boleh di-commit |
| T9 | Penyalahgunaan aplikasi di perangkat root | Root/jailbreak, hook runtime | Dibatasi oleh TLS + secure storage standar platform | Deteksi root/jailbreak dan biometric binding **belum** diimplementasikan |
| T10 | Dependency rentan | Paket usang/berbahaya | Versi dipin di `pubspec.lock`; `flutter pub get` dan audit dependensi dicatat | Belum ada pemindaian CVE otomatis/OSV di CI pada sesi ini; 47 paket memiliki versi lebih baru yang tidak kompatibel dengan constraint |
| T11 | Signing key bocor / build tidak tepercaya | Debug signing key dipakai untuk release | Didokumentasikan sebagai blocker; keystore produksi belum dibuat | Build saat ini **belum layak publikasi** karena masih debug signing |

## 6. Asumsi dan batasan

- Tidak ada perangkat Android/emulator dan tidak ada project Firebase/Play
  Console, sehingga T3, T4, dan T5 diverifikasi lewat kode, unit/widget test,
  manifest/APK, dan build web mode demo — bukan uji perangkat nyata.
- Backend kampus (`example-campus-api.test`) adalah alamat mock; host nyata dan
  fingerprint sertifikat harus dikonfigurasi saat integrasi.
- Enkripsi at-rest mengandalkan Keystore/Keychain platform melalui
  `flutter_secure_storage`; tidak ada lapisan enkripsi aplikasi tambahan.
- Keamanan sisi server (otorisasi, rate limiting, validasi token) berada di
  luar ruang lingkup aplikasi klien ini.
