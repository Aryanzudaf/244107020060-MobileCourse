# 10 Week 10: AI Feature Integration

Minggu 10 mengintegrasikan **satu fitur AI nyata** ke proyek
`campus_notify` Minggu 7–9: **Asisten AI Kampus (Chat Interface)** pada
rute `/asisten-ai`. Fokus utamanya adalah arsitektur Clean Architecture,
keamanan API key, proteksi privasi (PII), pengendalian biaya/kuota, dan
desain fallback lokal saat layanan AI tidak tersedia.

Nama: Aryan Zuda F (NIM 244107020060, Kelas TI-3D)

## Fitur Utama

- **Halaman `/asisten-ai`** ([`AiChatPage`](lib/features/ai_chat/presentation/pages/ai_chat_page.dart)):
  antarmuka chat interaktif dengan chip saran pertanyaan cepat, indikator
  loading, dan gelembung pesan user/AI.
- **Integrasi LLM API + Secure Storage** ([`AiChatRepositoryImpl`](lib/features/ai_chat/data/ai_chat_repository_impl.dart)):
  memanggil Gemini REST API via `Dio` dengan timeout, sementara API key
  disimpan terenkripsi di `FlutterSecureStorage` (tidak pernah di-hardcode).
- **Proteksi Privasi di Domain** ([`AskCampusAssistant`](lib/features/ai_chat/domain/usecases/ask_campus_assistant.dart)):
  menyensor pola NIK (16 digit) dan nomor HP (`08xx`/`+62xx`) sebelum
  prompt dikirim ke API eksternal; konteks hanya berisi judul & ringkasan
  pengumuman kampus.
- **Fallback Lokal & Error Handling**: bila offline, API error, atau API
  key belum diatur, aplikasi menampilkan `MaterialBanner` ramah dan
  memberikan jawaban fallback deterministik berbasis pengumuman lokal
  (ditandai badge `Fallback Lokal`).
- **Kontrol Biaya & Kuota**: cache respons in-memory untuk pertanyaan
  berulang serta batas maksimal 20 request per sesi.
- **Navigasi Beranda**: tombol **"Tanya Asisten AI"** ditambahkan di
  [`HomePage`](lib/features/push/presentation/pages/home_page.dart).

## Risiko, Privasi, dan Mitigasi Biaya

| Risiko | Dampak | Mitigasi di `campus_notify` |
| :--- | :--- | :--- |
| Kebocoran API key | Penyalahgunaan kuota & tagihan | Key disimpan di `FlutterSecureStorage` melalui dialog `obscureText: true`, tidak pernah ditulis di kode sumber atau log |
| Kebocoran data pribadi (PII) | Pelanggaran privasi mahasiswa | `AskCampusAssistant.sanitizePii()` menyensor pola NIK & nomor HP sebelum request; hanya konteks pengumuman publik yang dikirim |
| Biaya API melonjak | Rate limit / kuota habis | Cache respons in-memory untuk query berulang, pembatasan panjang prompt (300 karakter), dan batas 20 request/sesi |
| Layanan AI error / offline | Aplikasi macet / UX buruk | Timeout Dio (10s/20s), pemetaan ke `Failure`, `MaterialBanner` informatif, dan fallback jawaban lokal dari pengumuman tersimpan |
| Halusinasi jawaban AI | Informasi jadwal salah | System prompt membatasi jawaban maksimal 3 kalimat hanya berdasarkan konteks pengumuman yang disuntikkan |

## Stack

- Flutter 3.50.0 (Dart 3.13.5), `material_ui`
- `flutter_riverpod` 3, `go_router` 18
- `dio` 5.11.1, `flutter_secure_storage` 11.2.0
- `flutter_test` untuk unit + widget test

## Struktur Folder

```text
10-week-10-ai-feature-integration/
├── README.md
├── docs/
│   └── ai-log.md                                       # system/user prompt, output awal, verifikasi, keputusan
├── lib/                                                # salinan file yang ditambah/diubah
│   ├── main.dart                                       # route /asisten-ai + override demo
│   ├── routes.dart                                     # konstanta AppRoutes.aiChat
│   └── features/
│       ├── ai_chat/
│       │   ├── domain/
│       │   │   ├── entities/chat_message.dart
│       │   │   ├── repositories/ai_chat_repository.dart
│       │   │   └── usecases/ask_campus_assistant.dart  # sanitasi PII + fallback lokal
│       │   ├── data/
│       │   │   └── ai_chat_repository_impl.dart        # Dio + SecureStorage + cache + kuota + Fake
│       │   └── presentation/
│       │       ├── pages/ai_chat_page.dart             # UI chat + banner error + dialog API key
│       │       └── providers/ai_chat_providers.dart    # AiChatNotifier (Riverpod 3)
│       └── push/presentation/pages/home_page.dart        # tombol "Tanya Asisten AI"
├── test/
│   ├── ask_campus_assistant_test.dart                  # 5 unit test domain (PII, validasi, fallback)
│   └── ai_chat_page_test.dart                          # 2 widget test (balasan AI & fallback banner)
└── screenshots/
    ├── 01-ai-chat-reply.png
    ├── 02-ai-chat-fallback.png
    ├── 03-home-with-ai.png
    └── 04-analyze-test.png
```

Kode proyek penuh yang dapat dijalankan berada di
[`07-week-7-clean-architecture/campus_notify/`](../07-week-7-clean-architecture).

## Cara Menjalankan

```bash
cd 07-week-7-clean-architecture/campus_notify
flutter pub get
flutter run -d chrome --web-launch-url="http://localhost:8080/?demo=home#/asisten-ai"
```

URL demo deterministik (tanpa memerlukan API key asli):

```text
http://localhost:<port>/?demo=home#/                                        # beranda + tombol AI
http://localhost:<port>/?demo=home&ai_q=Kapan%20jadwal%20UTS%3F#/asisten-ai # balasan AI normal
http://localhost:<port>/?demo=home&ai_error=1&ai_q=Kapan%20UTS%3F#/asisten-ai # mode offline / fallback
```

## Hasil Pengujian (Mesin Hijau)

```bash
flutter analyze
dart format --output=none --set-exit-if-changed lib test
flutter test
```

```text
Analyzing campus_notify...  No issues found!
Formatted 44 files (0 changed)
00:12 +38: All tests passed!
```

Cek aturan dependensi `domain/` (0 impor Flutter/Dio/Firebase):

```text
Get-ChildItem lib/features/*/domain -Recurse -Filter *.dart | Select-String -Pattern "package:(flutter|dio|firebase)"
(0 hasil)
```

## Screenshot

| **Beranda + Tombol Asisten AI** ![home](screenshots/03-home-with-ai.png) | **Chat Asisten AI (Normal)** ![chat](screenshots/01-ai-chat-reply.png) |
| --- | --- |

| **Fallback Mode Offline + Banner** ![fallback](screenshots/02-ai-chat-fallback.png) | **Analyze + 38 Test Hijau** ![hijau](screenshots/04-analyze-test.png) |
| --- | --- |

## Refleksi

1. **Fitur AI yang diintegrasikan dan alasannya:**
   Saya mengintegrasikan **Asisten AI Kampus (Chat Interface)** pada
   `campus_notify` karena mahasiswa sering mencari informasi cepat terkait
   jadwal kuliah dan UTS dari pengumuman yang panjang; antarmuka tanya-jawab
   ringkas jauh lebih efektif dibanding membaca satu per satu detail pengumuman.
2. **Perlindungan privasi pengguna:**
   API key disimpan di `FlutterSecureStorage` (bukan kode sumber), konteks
   yang dikirim ke LLM hanya judul/isi pengumuman kampus yang bersifat publik,
   dan fungsi `AskCampusAssistant.sanitizePii()` menyensor pola NIK serta
   nomor telepon sebelum request dikirim.
3. **Fallback jika layanan AI error:**
   Aplikasi menangkap kegagalan jaringan/autentikasi/rate-limit menjadi
   `Failure` terstruktur, menampilkan `MaterialBanner` yang informatif,
   dan secara otomatis menjawab dari pencarian kata kunci pengumuman lokal
   dengan badge `Fallback Lokal`.
4. **Pembelajaran tentang UX fitur AI di mobile:**
   Pengguna mobile membutuhkan umpan balik instan (chip pertanyaan cepat dan
   indikator loading yang jelas) serta degradasi yang anggun (*graceful
   degradation*) agar aplikasi tetap berguna meski koneksi terputus atau kuota
   API habis.

## Referensi

- [Modul Codelab Minggu 10: Integrasi Fitur AI](https://jti-polinema.github.io/flutter-codelab/10-minggu-10-ai-feature-integration/index.html)
- [Google Gemini AI API](https://ai.google.dev/)
- [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage)
- [Dio HTTP Client](https://pub.dev/packages/dio)
- [Riverpod: Getting started](https://riverpod.dev/docs/introduction/getting_started)
