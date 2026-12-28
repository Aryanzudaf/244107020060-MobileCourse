# Catatan Penggunaan AI untuk Analisis Log — Minggu 14

Bagian ini mendokumentasikan bagaimana asisten AI dipakai saat memeriksa log
lokal Minggu 14, konteks yang diberikan (sudah disamarkan), saran yang
dihasilkan, serta cara setiap saran diverifikasi. **Tidak ada log pengguna
nyata, kredensial, atau data pribadi yang dikirim ke AI.** Semua log berasal
dari test/build lokal dengan data sintetis.

## Konteks yang diberikan

1. Ringkasan konfigurasi: Flutter 3.50.3, Dart 3.14.3, target Android,
   `firebase_core`/`firebase_analytics`/`firebase_crashlytics` aktif tanpa
   `google-services.json`.
2. Potongan log test yang sudah disamarkan (di bawah).
3. Kode `LocalTelemetryService`, `FirebaseTelemetryService`,
   `installGlobalErrorHandlers`, dan `TelemetryPage`.

### Log 1 — test adapter Firebase sebelum perbaikan

```text
00:01 +5 -1: FirebaseTelemetryService mencerminkan data ke penyimpanan lokal [E]
  Expected: return normally
    Actual: <Closure: () => void>
     Which: threw FirebaseException:<[core/no-app] No Firebase App '[DEFAULT]' has been created - call Firebase.initializeApp()>
  test\telemetry_test.dart 115:5
```

### Log 2 — sesudah perbaikan

```text
TELEMETRY event=screen_view params={screen_name: home}
TELEMETRY kirim analytics gagal: [core/no-app] No Firebase App '[DEFAULT]' has been created - call Firebase.initializeApp()
TELEMETRY error fatal=false context=- summary=Bad state: email [email]
TELEMETRY kirim crashlytics gagal: [core/no-app] No Firebase App '[DEFAULT]' has been created - call Firebase.initializeApp()
TELEMETRY event=beta_feedback_sent params={screen_name: ai_chat}
```

### Log 3 — error yang disamarkan pada demo

```text
TELEMETRY error fatal=false context=demo_telemetry summary=Bad state: Uji error: email [email], password=[redacted], HP [phone], NIK [nik], URL [url]
```

## Prompt yang dipakai (ringkas)

> Dari log di atas dan kode adapter, jelaskan kemungkinan penyebab
> `FirebaseException [core/no-app]`, apakah ada risiko data sensitif bocor ke
> log/Crashlytics, dan usulkan perbaikan yang bisa diverifikasi dengan test.
> Jangan mengarang hasil dashboard. Sebutkan bukti yang diperlukan untuk
> setiap hipotesis.

## Hipotesis dan verifikasi

| Hipotesis | Dasar | Perbaikan | Verifikasi |
| --- | --- | --- | --- |
| Getter `FirebaseAnalytics.instance` dapat melempar **sinkron** bila app default belum dibuat, sehingga `try/catch` di sekitar future saja tidak cukup | Log 1: closure melempar `FirebaseException` saat dipanggil langsung di dalam `expect` | Bungkus akses `FirebaseAnalytics.instance` + pemanggilan `logEvent` dalam `try/catch`; kegagalan async ditangani `catchError` | Test adapter dijalankan ulang: tidak ada exception keluar; kegagalan muncul sebagai `TELEMETRY kirim analytics gagal` |
| Error asli yang dikirim ke Crashlytics dapat memuat email/token | `recordError` menerima `Object error` bebas; teks error demo memuat data sintetis sensitif | Ringkasan dan context di-`redact`; Crashlytics menerima `StateError(<ringkasan tersamarkan>)` dan custom key yang sudah bersih | Test redaksi + test adapter memastikan ringkasan tidak memuat `a@b.c`/`rahasia` |
| Test unit saja tidak cukup untuk membuktikan dashboard menerima laporan | Tidak ada project Firebase dan tidak ada perangkat | Jangan mengklaim verifikasi dashboard; siapkan langkah aktivasi dan status "belum terverifikasi" | Status ditulis eksplisit di `release-report.md` dan README |
| Penambahan izin `INTERNET` diperlukan agar build release dapat memanggil API/Firebase/AI | Manifest utama sebelumnya tidak memiliki izin `INTERNET`; build release tidak dapat mengakses jaringan | Tambahkan `<uses-permission android:name="android.permission.INTERNET"/>` | Diperiksa pada manifest hasil merge/`aapt dump permissions` setelah build (lihat laporan rilis) |

## Yang tidak diberikan ke AI

- Token FCM, API key Gemini, password, email asli, NIK, nomor HP.
- Isi chat AI, isi pengumuman, atau data pengguna nyata.
- `google-services.json`, keystore, atau isi secret CI.

## Batasan

- Saran AI tidak dianggap bukti. Setiap perbaikan diverifikasi dengan test
  lokal, `flutter analyze`, dan build ulang.
- Kesimpulan tentang crash-free users, retensi, atau dampak pengguna **tidak
  dapat** dibuat karena belum ada data beta nyata.
- Analisis log build Gradle (peringatan AGP/Kotlin) juga dilakukan dengan
  bantuan AI pada Minggu 13 dan masih tercatat sebagai tindak lanjut.
