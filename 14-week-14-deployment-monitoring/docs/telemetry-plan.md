# Rencana Telemetry dan Privasi — Minggu 14

Dokumen ini adalah kontrak pengumpulan sinyal untuk kandidat beta
`campus_notify 1.1.0+3`: event apa yang boleh dikirim, parameter apa yang
boleh menyertainya, bagaimana data sensitif disamarkan, dan apa yang tidak
boleh pernah dikirim ke layanan monitoring.

## Prinsip

1. **Data minimization** — hanya aksi yang diperlukan untuk mengevaluasi beta.
2. **Allowlist, bukan blocklist** — event dan parameter di luar daftar ditolak.
3. **Tanpa data pribadi** — email, NIK, nomor HP, token, API key, isi chat, dan
   teks bebas tidak dikirim ke Analytics/Crashlytics maupun ke AI.
4. **Error disamarkan sebelum keluar perangkat** — Crashlytics menerima
   ringkasan yang sudah di-redact, bukan objek exception mentah.
5. **Mode demo tidak mengirim apa pun** — `?demo=...` selalu memakai
   `LocalTelemetryService` di memori.
6. **Tanpa identifier iklan** — izin `AD_ID` dan `ACCESS_ADSERVICES_*` yang
   dibawa Firebase Analytics dihapus lewat manifest merger karena aplikasi
   kampus tidak memakai iklan/atribusi.

## Taksonomi event

| Event | Parameter | Nilai yang diizinkan | Kapan dipicu | Kegunaan evaluasi |
| --- | --- | --- | --- | --- |
| `screen_view` | `screen_name` | `login`, `home`, `announcement_list`, `announcement_detail`, `ai_chat`, `telemetry` | Saat halaman dibuka | Mengetahui layar yang benar-benar dikunjungi tester |
| `auth_login` | `result` | `success`, `failure` | Setelah login berhasil/gagal | Mengukur rasio login berhasil dan menemukan hambatan masuk |
| `beta_feedback_sent` | `screen_name` | `home`, `announcement_list`, `ai_chat` | Tester memilih layar pada dialog umpan balik beta | Menandai fokus peninjauan tester tanpa teks bebas |

Event yang **tidak** dicatat: ketikan pencarian, isi pengumuman yang dibaca,
pertanyaan/isi chat AI, API key, email login, token FCM, dan ID perangkat.

Implementasi allowlist: `lib/core/telemetry/telemetry_service.dart`
(`LocalTelemetryService.isAllowedEvent`). Event dengan nama asing, parameter
ekstra, nilai di luar enum, atau jumlah parameter berbeda akan dibuang.

## Penyamaran error

`LocalTelemetryService.redact` dijalankan sebelum error disimpan, dicetak ke
log debug, atau dikirim ke Firebase. Aturan:

| Pola sensitif | Pengganti |
| --- | --- |
| Email | `[email]` |
| 16 digit angka (NIK) | `[nik]` |
| Nomor HP `+62...` / `0...` | `[phone]` |
| URL `http(s)://...` | `[url]` |
| `Bearer <token>` | `Bearer [token]` |
| `key=...`, `token=...`, `password=...`, `secret=...` | `<nama>=[redacted]` |
| Token panjang ≥ 24 karakter | `[token]` |

Pesan dipotong maksimal 200 karakter. `context` error juga melewati redaksi
yang sama. Perhatikan bahwa ini adalah lapisan pertahanan tambahan: pemanggil
tetap tidak boleh memasukkan data pribadi ke pesan error.

## Pemetaan ke Firebase (bila tersedia)

Paket `firebase_analytics` dan `firebase_crashlytics` sudah ditambahkan ke
`pubspec.yaml`, dan `FirebaseTelemetryService` sudah diimplementasikan. Namun
**belum ada project Firebase/`google-services.json`** pada pengerjaan ini,
sehingga adapter belum terverifikasi terhadap dashboard.

| Kanal | Perilaku adapter |
| --- | --- |
| Analytics | Meneruskan event yang lolos allowlist; parameter hanya String/num/bool |
| Crashlytics | `recordError(StateError(<ringkasan tersamarkan>), stack, reason: ..., fatal: ...)`; context disimpan sebagai custom key `telemetry_context` setelah redaksi |
| Lokal | Semua data tetap dicerminkan ke `LocalTelemetryService` untuk verifikasi di halaman Telemetri Lokal |
| Gagal kirim | Ditangkap; dicatat sebagai `TELEMETRY kirim ... gagal` dengan pesan yang disamarkan; aplikasi tidak crash |

Error global dipasang oleh `installGlobalErrorHandlers`
(`lib/core/telemetry/telemetry_error_handlers.dart`):

- `FlutterError.onError` → `fatal: true`, `context: 'flutter_framework'`,
  lalu meneruskan ke handler Flutter sebelumnya.
- `PlatformDispatcher.instance.onError` → `fatal: true`,
  `context: 'platform_dispatcher'`, mengembalikan `true`.

### Langkah aktivasi saat project Firebase tersedia

1. Buat project Firebase dan daftarkan aplikasi Android
   `com.aryanzudaf.campus_notify`.
2. Jalankan `flutterfire configure` (atau unduh `google-services.json`) pada
   mesin/CI dengan secret yang aman. **Jangan commit** `google-services.json`
   atau file konfigurasi lain yang memuat kunci.
3. Aktifkan Crashlytics dan Analytics di console Firebase; tambahkan plugin
   Gradle yang disyaratkan dokumentasi FlutterFire saat itu.
4. Build **release** ke perangkat uji (bukan data produksi).
5. Picu event non-sensitif (mis. buka beranda, `screen_view`) dan satu error
   non-fatal dari halaman Telemetri Lokal.
6. Tunggu pemrosesan, lalu periksa:
   - Analytics → event `screen_view` dengan parameter `screen_name`;
   - Crashlytics → issue non-fatal dengan versi `1.1.0 (3)`, pesan tersamarkan,
     dan stack trace; pastikan tidak ada email/token di laporan.
7. Catat URL/tanggal verifikasi pada `release-report.md`. Uji crash fatal hanya
   mengikuti panduan resmi dan hanya pada build/perangkat uji.

## Verifikasi yang sudah dilakukan

- Unit test allowlist, redaksi, batas 100 record, `recordError` fatal/non-fatal,
  handler global, dan pencatatan `auth_login` → `test/telemetry_test.dart`.
- Widget test halaman Telemetri Lokal: event tampil, error tampil tersamarkan,
  dialog umpan balik mencatat `beta_feedback_sent` dengan parameter benar.
- Test adapter Firebase tanpa app: kegagalan Firebase ditangkap dan data tetap
  tercermin di penyimpanan lokal.
- Belum ada verifikasi dashboard, perangkat fisik, atau pengiriman jaringan
  nyata karena tidak ada project Firebase/perangkat pada lingkungan ini.
