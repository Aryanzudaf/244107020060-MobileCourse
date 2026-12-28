# Laporan Pengujian — Minggu 12

Dokumen ini mencatat strategi, skenario, hasil eksekusi, cakupan kode, dan
temuan yang belum terselesaikan untuk `campus_notify` (project Minggu 7).

## 1. Ringkasan hasil

| Pemeriksaan | Perintah | Hasil |
| --- | --- | --- |
| Format | `dart format --output=none --set-exit-if-changed lib test integration_test` | 49 file diperiksa, **0 berubah** |
| Analisis statis | `flutter analyze` | **No issues found!** |
| Test unit + widget | `flutter test` | **59 test lulus** (44 lama + 15 baru) |
| Coverage | `flutter test --coverage` | **59 test lulus**, **627/762 baris = 82,3%** |
| Test integrasi | `flutter test integration_test/app_test.dart` | **Belum dapat dieksekusi** — tidak ada perangkat/emulator Android (lihat bagian 6) |

Bukti visual: [`screenshots/01-format-analyze.png`](../screenshots/01-format-analyze.png),
[`02-test-59-lulus.png`](../screenshots/02-test-59-lulus.png),
[`03-coverage-82-persen.png`](../screenshots/03-coverage-82-persen.png),
[`04-integration-test-kendala.png`](../screenshots/04-integration-test-kendala.png).
Screenshot dirender dari output terminal nyata; path proyek hanya diringkas
agar muat, isi output tidak diubah.

## 2. Strategi pengujian

| Lapisan | Fokus | Jumlah |
| --- | --- | --- |
| Unit | Aturan domain, validasi, pemetaan error, cache/kuota, sanitasi PII | 11 test QA baru (ditambah test unit lama) |
| Widget | Interaksi UI, state sukses/error, regresi dialog | 4 test QA baru (ditambah test widget lama) |
| Integrasi | Alur lintas layar: login → beranda → cari → detail | 1 skenario (belum tereksekusi di perangkat) |

Prinsip yang dipakai:

- Menguji **perilaku**, bukan detail implementasi: hasil yang dilihat pengguna
  atau kontrak repository/use case.
- Dependensi eksternal diganti fake/stub: `FakeAiChatRepository`,
  `MemorySessionStore`, `FakePushService`, `_StubAdapter` untuk Dio, dan
  `FlutterSecureStorage.setMockInitialValues` untuk secure storage.
- Setiap jalur sukses dilengkapi kasus input tidak valid, batas, dan error.
- Test baru tidak menambah dependency runtime; hanya `integration_test` dari
  Flutter SDK pada `dev_dependencies`.

## 3. Perubahan yang dibuat

| File | Perubahan |
| --- | --- |
| `pubspec.yaml` | Menambahkan `integration_test` (SDK Flutter) di `dev_dependencies` |
| `test/qa_unit_test.dart` | 11 test unit baru (login, asisten AI, repository AI dengan Dio stub) |
| `test/qa_widget_test.dart` | 4 test widget baru (login/logout, pencarian, error + retry, dialog API key) |
| `integration_test/app_test.dart` | 1 skenario integrasi alur utama aplikasi |
| `lib/features/ai_chat/presentation/pages/ai_chat_page.dart` | Perbaikan bug `TextEditingController` dipakai setelah di-dispose pada dialog API key |

Suite lama (44 test di 12 file) tetap dijalankan tanpa dihapus:

| File test lama | Jumlah |
| --- | ---: |
| `ai_chat_page_test.dart` | 2 |
| `announcement_list_test.dart` | 2 |
| `ask_campus_assistant_test.dart` | 5 |
| `auth_data_test.dart` | 6 |
| `core_format_test.dart` | 3 |
| `get_announcement_test.dart` | 3 |
| `login_usecase_test.dart` | 3 |
| `performance_optimization_test.dart` | 6 |
| `push_fake_test.dart` | 2 |
| `review_fixes_test.dart` | 3 |
| `search_announcements_test.dart` | 5 |
| `widget_test.dart` | 4 |
| **Total lama** | **44** |

## 4. Skenario pengujian baru

### 4.1 Unit (`test/qa_unit_test.dart`)

| Skenario | Jenis | Test | Hasil |
| --- | --- | --- | --- |
| Email kosong dan password kosong ditolak sebelum repository dipanggil | Input tidak valid | `Login ... menolak email kosong dan password kosong` | Lulus |
| Password 5 karakter ditolak, 6 karakter diterima | Batas | `Login ... batas panjang password: 5 ditolak, 6 diterima` | Lulus |
| Pertanyaan lebih dari 300 karakter dipotong sebelum dikirim | Batas | `AskCampusAssistant ... memotong pertanyaan yang melebihi 300 karakter` | Lulus |
| Nomor HP `+62...` dan NIK 16 digit disensor | Privasi | `AskCampusAssistant ... menyensor nomor HP format +62 dan NIK 16 digit` | Lulus |
| Konteks pengumuman kosong tetap menghasilkan prompt yang valid | Kasus tepi | `AskCampusAssistant ... fallback umum saat daftar pengumuman kosong` | Lulus |
| API key di-trim, disimpan, dan `hasApiKey` bernilai benar; key kosong ditolak | Sukses + tidak valid | `AiChatRepositoryImpl ... menyimpan API key ter-trim dan melaporkan hasApiKey` | Lulus |
| Respons Gemini valid di-parse; permintaan kedua memakai cache tanpa HTTP baru | Sukses | `AiChatRepositoryImpl ... sukses mem-parse jawaban dan cache mencegah request kedua` | Lulus |
| Respons dengan `parts` kosong menjadi `NetworkFailure` | Error | `AiChatRepositoryImpl ... respons dengan parts kosong menjadi failure` | Lulus |
| HTTP 429 dipetakan ke pesan rate limit dan 403 ke pesan API key tidak valid | Error | `AiChatRepositoryImpl ... memetakan 429 dan 403 ke pesan ramah` | Lulus |
| Request ke-21 dalam satu sesi ditolak tanpa memanggil HTTP lagi | Batas | `AiChatRepositoryImpl ... kuota 20 request per sesi membatasi request ke-21` | Lulus |
| Tanpa API key mengembalikan `AuthFailure` dan tidak memanggil Dio | Input tidak valid | `AiChatRepositoryImpl ... tanpa API key mengembalikan AuthFailure tanpa memanggil Dio` | Lulus |

### 4.2 Widget (`test/qa_widget_test.dart`)

| Skenario | Jenis | Test | Hasil |
| --- | --- | --- | --- |
| Login valid membuka beranda, token tersimpan, logout menghapus token dan kembali ke login | Sukses | `login valid membuka beranda, logout kembali ke login` | Lulus |
| Mengetik kata kunci memfilter daftar; tombol hapus mengembalikan daftar penuh | Interaksi | `pencarian daftar merespons ketikan dan tombol hapus` | Lulus |
| Repository gagal menampilkan pesan error dan tombol `Coba lagi` memicu pengambilan ulang | Error | `daftar menampilkan error dan tombol Coba lagi` | Lulus |
| Dialog API key menyimpan kunci ter-trim dan menampilkan konfirmasi | Sukses + regresi | `dialog API key menyimpan kunci lewat repository` | Lulus |

### 4.3 Integrasi (`integration_test/app_test.dart`)

| Skenario | Cakupan | Status |
| --- | --- | --- |
| Login → beranda → `Cari pengumuman` → cari `jadwal` → buka detail `Jadwal kuliah berubah` dan lihat `Pindah ke Ruang A2` | Router, provider Riverpod, halaman login/beranda/daftar/detail | **Belum dieksekusi** — butuh perangkat/emulator Android |

Test integrasi memakai aplikasi nyata (`CampusNotifyApp`) dengan batas
platform berupa fake deterministik (`MemorySessionStore`, `FakePushService`,
`FakeAiChatRepository`) agar tidak bergantung Firebase, jaringan, atau API key
sungguhan.

## 5. Bug yang ditemukan dan diperbaiki

Saat test widget dialog API key pertama kali dijalankan, Flutter melempar:

```text
A TextEditingController was used after being disposed.
Once you have called dispose() on a TextEditingController, it can no longer be used.
```

**Penyebab:** `_showApiKeyDialog` membuat `TextEditingController`, menunggu
`showDialog`, lalu langsung memanggil `dispose()` setelah dialog ditutup.
Animasi keluar dialog masih membangun `TextField` yang memakai controller
tersebut.

**Perbaikan:** dialog diekstrak menjadi `_ApiKeyDialog` (`StatefulWidget`)
yang memiliki controller sendiri dan membuangnya di `dispose()` state.
Tombol `Batal`/`Simpan` dinonaktifkan saat proses simpan berjalan.

**Bukti regresi:** test `dialog API key menyimpan kunci lewat repository`
sebelum perbaikan gagal dengan exception di atas; sesudah perbaikan lulus.
Test ini sekarang menjaga agar perubahan dialog berikutnya tidak
memperkenalkan kembali kebocoran siklus hidup controller.

## 6. Kendala eksekusi test integrasi

Lingkungan pengembangan hanya memiliki target Chrome dan Edge. Tidak ada
perangkat Android fisik atau AVD yang terpasang.

Perintah yang dicoba dan hasilnya:

```text
> flutter emulators
Unable to find any emulator sources. Please ensure you have some Android AVD images available.

> adb devices
List of devices attached
(kosong)

> flutter test integration_test/app_test.dart
More than one device connected; please specify a device with the '-d <deviceId>' flag...
Chrome (web) • chrome • web-javascript
Edge (web)   • edge   • web-javascript
No devices are connected...

> flutter test integration_test/app_test.dart -d chrome
Web devices are not supported for integration tests yet.
```

Perintah yang akan dipakai setelah perangkat/emulator tersedia:

```bash
flutter test integration_test/app_test.dart -d <device_id>
```

Sampai perintah itu berhasil di perangkat, status skenario integrasi tetap
**belum terverifikasi pada perangkat** dan tidak diklaim lulus.

## 7. Analisis coverage

Laporan lengkap per file ada di
[`coverage-summary.md`](coverage-summary.md) (dihasilkan dari
`coverage/lcov.info`).

- **Total:** 627 dari 762 baris tercakup = **82,3%**.
- Fitur inti sudah tinggi: `AskCampusAssistant` 100%, `ai_chat_page.dart`
  95,6%, `ai_chat_repository_impl.dart` 95,0%, `announcement_list_page.dart`
  98,6%, `announcement_page.dart` 95,2%.
- Celah utama:
  - `firebase_push_service.dart` 0% — bergantung Firebase/perangkat.
  - `perf_announcement_repository.dart` 0% — hanya dipakai mode demo
    `?perf=N`.
  - `routes.dart` 0% dan `main.dart` 44,6% — bootstrap, guard demo, dan
    inisialisasi Firebase belum seluruhnya diuji.
  - `session_store_impl.dart` 47,4% — `MemorySessionStore` teruji, implementasi
    `FlutterSecureStorage` asli belum dijalankan di perangkat.
  - `auth_providers.dart` 69,0% dan `api_errors.dart` 71,4% — beberapa cabang
    error belum dieksekusi.

Coverage mengukur baris yang dijalankan, bukan jaminan seluruh perilaku
diperiksa. Angka ini dipakai sebagai petunjuk prioritas, bukan target yang
dikejar dengan test kosong.

## 8. Temuan yang belum terselesaikan

| Temuan | Dampak | Status / rencana |
| --- | --- | --- |
| Test integrasi belum berjalan di perangkat/emulator | Alur lintas layar pada runtime Android belum terbukti | Jalankan `flutter test integration_test/app_test.dart -d <device_id>` saat AVD/perangkat tersedia |
| `FirebasePushService` 0% coverage | Inisialisasi FCM, refresh token, dan handler background belum teruji otomatis | Butuh `google-services.json` + perangkat; tambahkan test instrumented atau fake platform channel |
| Penyimpanan aman asli belum diuji di perangkat | Perilaku Keystore/Keychain nyata belum terverifikasi | Uji manual/instrumented setelah hardening Minggu 15 |
| Cabang bootstrap `main.dart` dan `routes.dart` belum tercakup | Perubahan guard/demo flag berisiko regresi tanpa test | Tambahkan widget test untuk variasi `?demo=` dan `?autofail=` bila diperlukan |
| `AuthRepositoryMock` memakai jeda tetap 500 ms | Test login memompa waktu tetap agar menunggu jeda ini; test lebih lambat | Bukan cacat perilaku pengguna; dapat dibuat dapat dikonfigurasi/dihapus saat backend nyata dipasang |
| Belum ada ambang coverage/CI otomatis | Coverage dan test belum menjadi gate otomatis di repository | Direncanakan pada Minggu 13 (CI/CD) |

## 9. Refleksi

- **Bug yang paling mungkin terlewat tanpa test:** kebocoran siklus hidup
  `TextEditingController` pada dialog API key. Bug ini hanya muncul saat
  dialog ditutup ketika animasi keluar masih berjalan, sehingga mudah lolos
  dari pengujian manual. Test widget berhasil menangkapnya. Kasus batas
  seperti kuota 20 request dan pemetaan HTTP 429/403 juga sulit diverifikasi
  manual secara konsisten.
- **Bagian yang perlu fake:** repository data, `SecureStorage`, layanan push,
  dan klien HTTP. Fake membuat test cepat, tidak butuh internet/API key
  sungguhan, dan hasilnya deterministik untuk jalur sukses maupun error.
- **Perbedaan nilai widget dan integrasi:** test widget memberi umpan balik
  cepat untuk interaksi satu halaman dan variasi error; test integrasi
  memeriksa bahwa router, provider, dan halaman benar-benar tersambung dalam
  aplikasi utuh. Keduanya saling melengkapi, bukan pengganti.

## 10. Cara mengulang pengujian

```bash
cd 07-week-7-clean-architecture/campus_notify

flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter test --coverage

# opsional, jika perangkat/emulator Android tersedia
flutter test integration_test/app_test.dart -d <device_id>
```

`coverage/lcov.info` dapat divisualisasikan dengan `genhtml` atau ekstensi
coverage di editor. Ringkasan angka pada dokumen ini dihitung langsung dari
`DA:` pada `coverage/lcov.info`.
