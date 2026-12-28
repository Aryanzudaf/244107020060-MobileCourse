# Rencana Pengujian Beta — Minggu 14

Rencana ini menjelaskan cara mendistribusikan kandidat `campus_notify
1.1.0+3`, menguji alur utama, dan memutuskan lanjut/tahan. **Belum ada
distribusi atau pengujian perangkat yang benar-benar dijalankan** pada
pengerjaan ini karena tidak tersedia akses Play Console/Firebase project dan
perangkat Android. Lihat status aktual di `release-report.md`.

## Kandidat

| Item | Nilai |
| --- | --- |
| Versi | `1.1.0+3` (`versionName 1.1.0`, `versionCode 3`) |
| Commit | `bedd07b23c461820bcd2d2f2194f4b65f2101d62` |
| Artefak | `app-release.aab` (dan APK untuk distribusi privat) |
| Signing | **debug key** — hanya untuk uji internal, belum untuk publikasi |
| Data | Gunakan akun/data uji, bukan data produksi |

## Jalur distribusi

### Opsi A — Google Play Internal testing (bila akses tersedia)

1. Di Play Console, pilih aplikasi (atau buat) dengan package
   `com.aryanzudaf.campus_notify`.
2. Buka **Testing → Internal testing**.
3. Tambahkan daftar email tester yang diundang.
4. Buat rilis, unggah `app-release.aab`, isi catatan rilis (versi, commit,
   perubahan, batasan yang diketahui), dan tinjau peringatan console.
5. Mulai distribusi, kirim tautan opt-in hanya kepada tester.
6. Catat nama rilis, tanggal, daftar tester (tanpa data pribadi berlebih), dan
   versi yang terdistribusi.

### Opsi B — Firebase App Distribution (alternatif privat)

1. Siapkan project Firebase dan aplikasi Android bila belum ada.
2. Unggah `app-release.apk` (bukan AAB) ke App Distribution untuk grup tester.
3. Catat rilis, build number, dan tester yang diundang.
4. Tetap perlukan bukti instalasi dan hasil pengujian pada perangkat.

### Opsi C — Distribusi file privat yang disetujui pengajar

Hanya bila dua opsi di atas tidak tersedia. Bagikan APK secara terbatas,
catat penerima dan versi, dan tetap jalankan daftar uji di bawah.

## Daftar uji perangkat

Untuk setiap kasus catat: versi/build, tipe perangkat, versi Android, langkah
reproduksi, hasil yang diharapkan, hasil aktual, dan bukti yang sudah
disamarkan.

| ID | Alur | Langkah | Hasil yang diharapkan |
| --- | --- | --- | --- |
| T01 | Instalasi | Pasang build pada perangkat bersih | Aplikasi terpasang dan terbuka tanpa crash |
| T02 | Login valid | Masuk dengan akun uji | Beranda tampil, token tidak terlihat penuh |
| T03 | Login tidak valid | Masuk dengan kredensial salah | Pesan error ramah, tetap di halaman login |
| T04 | Daftar & pencarian | Buka daftar, ketik kata kunci, hapus query | Hasil tersaring dan kembali lengkap |
| T05 | Detail pengumuman | Buka salah satu pengumuman | Judul/isi tampil |
| T06 | Asisten AI | Buka chat, ajukan pertanyaan, coba tanpa API key | Fallback lokal/error ramah, tidak ada crash |
| T07 | Notifikasi | Kirim notifikasi uji saat foreground/background/terminated | Banner/notifikasi muncul dan membuka detail yang benar |
| T08 | Telemetri lokal | Buka **Telemetri Lokal**, catat `screen_view`, simulasikan error | Event tampil; error tampil dengan `[email]`, `[phone]`, `[redacted]`, tanpa data asli |
| T09 | Umpan balik beta | Di Telemetri Lokal, pilih **Kirim umpan balik beta** lalu pilih layar | Event `beta_feedback_sent` bertambah dengan `screen_name` yang dipilih |
| T10 | Stabilitas | Putar layar, buka-tutup aplikasi, kembali ke beranda | Tidak ada crash/lag berat |

## Format laporan bug tester

```text
Versi/build : 1.1.0 (3)
Perangkat   : <merek/model> — Android <versi>
Alur        : T<xx>
Langkah     : 1) ... 2) ...
Harapan     : ...
Aktual      : ...
Bukti       : <screenshot/log yang sudah disamarkan>
```

Tester **tidak boleh** mengirim password, token, API key, email asli, NIK,
nomor HP, atau isi chat pribadi. Gunakan akun uji.

## Kriteria keputusan

Data agregat (crash-free users/sessions, jumlah issue, pengguna terdampak)
adalah sinyal, bukan bukti tunggal. Reproduksi dan cocokkan stack trace
sebelum menyimpulkan.

| Keputusan | Kondisi |
| --- | --- |
| **Tahan ekspansi** | Ada crash saat startup/login, kehilangan data, kebocoran data pribadi, atau alur utama (T02/T04/T05/T08) gagal |
| **Tahan sementara** | Crash-free sessions < 98% atau satu issue non-fatal berdampak pada > 10% tester aktif |
| **Lanjut** | Tidak ada blocker, crash-free sessions ≥ 99%, dan seluruh alur utama lulus pada perangkat uji |
| **Rollback/hentikan** | Rilis beta menyebabkan kerusakan data atau risiko keamanan; hentikan distribusi dan catat versi perbaikan |

Keputusan harus mencatat alasan, bukti, penanggung jawab, dan versi
perbaikan. Karena beta belum dijalankan, **belum ada keputusan lanjut/tahan
berdasarkan data pengguna**; keputusan saat ini adalah menahan distribusi luar
karena prasyarat keamanan/akses belum terpenuhi.
