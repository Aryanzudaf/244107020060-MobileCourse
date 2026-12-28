# Minggu 12 — Testing & Quality Assurance

Pengujian `campus_notify` (project Minggu 7) untuk memeriksa perilaku,
mencegah regresi, dan menemukan bug sebelum aplikasi berkembang. Fokus
minggu ini: menambah test unit, widget, dan satu skenario integrasi,
menjalankan coverage, lalu mencatat temuan secara jujur.

**Aryan Zuda F · NIM 244107020060 · TI-3D**

## Tujuan

- Menentukan lapisan pengujian yang tepat: unit untuk logika, widget untuk
  interaksi UI, integrasi untuk alur lintas layar.
- Menguji perilaku penting: sukses, input tidak valid, batas, dan error.
- Memisahkan dependensi dengan fake/stub agar test deterministik.
- Menemukan bug nyata lewat test dan mencegahnya kembali.
- Menggunakan coverage sebagai petunjuk prioritas, bukan sekadar angka.

## Ringkasan hasil

| Pemeriksaan | Hasil |
| --- | --- |
| `dart format --set-exit-if-changed` | 49 file diperiksa, **0 berubah** |
| `flutter analyze` | **No issues found!** |
| `flutter test` | **59 test lulus** (44 test lama + 15 test QA baru) |
| `flutter test --coverage` | **627/762 baris = 82,3%** |
| `integration_test/app_test.dart` | Ada dan lolos analisis, **belum dapat dieksekusi** di lingkungan ini |

![Quality gate: format dan analyze](screenshots/01-format-analyze.png)

![59 test lulus](screenshots/02-test-59-lulus.png)

## Yang ditambahkan

| File | Isi |
| --- | --- |
| `test/qa_unit_test.dart` | 11 test unit: validasi login, sanitasi PII & batas prompt AI, repository AI (fake Dio + secure storage palsu) |
| `test/qa_widget_test.dart` | 4 test widget: login/logout, pencarian + hapus, error + retry, dialog API key |
| `integration_test/app_test.dart` | 1 alur: login → beranda → cari pengumuman → detail |
| `pubspec.yaml` | Menambah `integration_test` dari Flutter SDK di `dev_dependencies` |
| `lib/features/ai_chat/presentation/pages/ai_chat_page.dart` | Perbaikan bug `TextEditingController` dipakai setelah di-dispose pada dialog API key |

## Skenario utama

- **Sukses:** login valid menyimpan sesi lalu logout menghapusnya; pencarian
  memfilter daftar dan tombol hapus mengembalikan daftar penuh; API key
  tersimpan ter-trim; respons Gemini valid di-cache sehingga permintaan kedua
  tidak memanggil HTTP lagi; dialog API key menyimpan kunci dan menampilkan
  konfirmasi.
- **Input tidak valid / batas:** email/password kosong ditolak sebelum
  repository dipanggil; password 5 vs 6 karakter; pertanyaan lebih dari 300
  karakter dipotong; API key kosong ditolak; kuota 20 request per sesi
  menolak request ke-21 tanpa HTTP.
- **Error:** `parts` kosong menjadi `NetworkFailure`; HTTP 429/403 dipetakan ke
  pesan ramah; tanpa API key mengembalikan `AuthFailure` tanpa memanggil Dio;
  repository gagal menampilkan error dan tombol `Coba lagi` memicu request
  ulang.
- **Privasi:** nomor HP `+62...` dan NIK 16 digit disensor sebelum masuk
  prompt.
- **Integrasi:** login → beranda → `Cari pengumuman` → cari `jadwal` → buka
  detail `Jadwal kuliah berubah` → lihat `Pindah ke Ruang A2`.

Detail lengkap setiap test, jenis kasus, dan hasilnya ada di
[`docs/testing-report.md`](docs/testing-report.md).

## Bug yang ditemukan dan diperbaiki

Test widget dialog API key awalnya gagal dengan:

```text
A TextEditingController was used after being disposed.
```

Dialog membuat `TextEditingController`, menunggu `showDialog`, lalu langsung
membuang controller setelah dialog ditutup — padahal animasi keluar masih
membangun `TextField`. Perbaikannya: dialog dijadikan `StatefulWidget`
(`_ApiKeyDialog`) yang memiliki dan membuang controller sendiri di
`dispose()`, serta menonaktifkan tombol selama penyimpanan. Test regresi
`dialog API key menyimpan kunci lewat repository` gagal sebelum perbaikan dan
lulus sesudahnya.

## Coverage

![Coverage 82,3%](screenshots/03-coverage-82-persen.png)

- **Total:** 627/762 baris = **82,3%** (rincian per file di
  [`docs/coverage-summary.md`](docs/coverage-summary.md)).
- Fitur inti tinggi: `AskCampusAssistant` 100%, `ai_chat_page.dart` 95,6%,
  `ai_chat_repository_impl.dart` 95,0%, `announcement_list_page.dart` 98,6%,
  `announcement_page.dart` 95,2%.
- Belum tercakup: `firebase_push_service.dart` (0%, butuh Firebase/perangkat),
  `perf_announcement_repository.dart` (0%, hanya mode demo `?perf=N`),
  `routes.dart` (0%), serta sebagian `main.dart` (44,6%) dan alur
  `FlutterSecureStorage` asli.

Coverage hanya menunjukkan baris yang dijalankan, bukan bukti semua perilaku
sudah diperiksa.

## Kendala test integrasi

`integration_test/app_test.dart` sudah ditulis dan lolos `flutter analyze`,
tetapi **belum dapat dijalankan** karena lingkungan ini tidak memiliki
perangkat atau emulator Android:

```text
> flutter emulators
Unable to find any emulator sources. Please ensure you have some Android AVD images available.

> adb devices
List of devices attached
(kosong)

> flutter test integration_test/app_test.dart
No devices are connected... (hanya Chrome/Edge yang terdeteksi)

> flutter test integration_test/app_test.dart -d chrome
Web devices are not supported for integration tests yet.
```

Perintah yang akan dipakai saat perangkat tersedia:

```bash
flutter test integration_test/app_test.dart -d <device_id>
```

![Kendala eksekusi integration test](screenshots/04-integration-test-kendala.png)

Status skenario integrasi tetap dianggap belum terverifikasi di perangkat,
bukan diklaim lulus.

## Temuan yang belum terselesaikan

1. **Test integrasi belum dieksekusi di perangkat/emulator** — perlu AVD atau
   ponsel Android; langkah di atas sudah disiapkan.
2. **`FirebasePushService` belum teruji otomatis (0% coverage)** — butuh
   `google-services.json`, Firebase project, dan perangkat nyata.
3. **Secure storage asli belum diuji di perangkat** — unit test memakai
   `FlutterSecureStorage.setMockInitialValues`; perilaku Keystore/Keychain
   nyata perlu pengujian instrumented/manual.
4. **Bootstrap `main.dart` dan `routes.dart` belum tercakup penuh** — variasi
   query `?demo=`, `?autofail=`, dan inisialisasi Firebase belum semua diuji.
5. **`AuthRepositoryMock` memakai jeda tetap 500 ms** — test login memompa
   waktu tetap untuk menunggu jeda tersebut; bukan cacat perilaku, tetapi
   memperlambat test dan sebaiknya dapat dikonfigurasi saat backend nyata
   dipasang.
6. **Gate coverage/CI belum ada** — direncanakan pada Minggu 13.

## Isi folder

```text
12-week-12-testing-quality-assurance/
├── README.md
├── docs/
│   ├── coverage-summary.md    # rincian coverage per file dari lcov.info
│   └── testing-report.md      # laporan lengkap skenario & temuan
├── integration_test/
│   └── app_test.dart          # 1 skenario integrasi alur utama
├── lib/                       # salinan kode final (34 file)
├── screenshots/               # 4 bukti eksekusi
├── test/                      # salinan test final (14 file, 59 test)
└── ...
```

## Cara menjalankan ulang

```bash
cd 07-week-7-clean-architecture/campus_notify

flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter test --coverage

# jika perangkat/emulator Android tersedia
flutter test integration_test/app_test.dart -d <device_id>
```

## Refleksi

- **Bug yang paling mungkin terlewat tanpa test:** kebocoran siklus hidup
  `TextEditingController` pada dialog API key. Bug hanya muncul saat animasi
  keluar dialog masih berjalan dan berhasil ditangkap test widget. Batas
  kuota 20 request serta pemetaan HTTP 429/403 juga sulit dicek manual secara
  konsisten.
- **Mengapa perlu fake:** repository, secure storage, push, dan HTTP
  diganti fake/stub agar test tidak bergantung internet, API key, atau
  Firebase; hasilnya cepat dan deterministik untuk jalur sukses maupun error.
- **Nilai widget vs integrasi:** test widget memberi umpan balik cepat untuk
  interaksi dan state satu halaman; test integrasi memeriksa keterhubungan
  router, provider, dan banyak halaman dalam aplikasi utuh. Keduanya saling
  melengkapi.

## Catatan verifikasi

- Suite lama 44 test tetap dijalankan dan lulus.
- 15 test QA baru: 11 unit + 4 widget; ditambah 1 skenario integrasi yang
  belum dieksekusi.
- Screenshot dirender dari output terminal nyata; hanya path proyek yang
  diringkas agar terbaca.
