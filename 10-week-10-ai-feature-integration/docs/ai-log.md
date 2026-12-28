# AI Log — Integrasi Fitur Asisten AI Kampus (Minggu 10)

Nama: Aryan Zuda F (NIM 244107020060, Kelas TI-3D)

Fitur yang diintegrasikan: **Asisten AI Kampus (Chat Interface)** pada proyek
`campus_notify` (`07-week-7-clean-architecture/campus_notify`), meneruskan
arsitektur Clean Architecture Minggu 7–9.

## 1. System Prompt & User Prompt

### System Prompt (di `AskCampusAssistant.systemPrompt`)

```text
Kamu adalah Asisten Kampus Polinema yang ramah. Jawab dalam Bahasa Indonesia
secara ringkas (maksimal 3 kalimat) berdasarkan konteks pengumuman yang
diberikan. Jangan pernah meminta atau mengulang data pribadi seperti NIK,
nomor telepon, atau alamat.
```

### User Prompt Template (dengan konteks anonim & sanitasi PII)

```text
Konteks pengumuman kampus:
- Kuliah pengganti Senin: Kuliah Pemrograman Mobile TI-3D pindah ke Selasa 10.00 di Ruang B1.
- UTS Pemrograman Mobile: UTS berlangsung 24 November 2026 di Laboratorium 3, dibawa laptop masing-masing.
- Jadwal kuliah berubah: Kelas Pemrograman Mobile TI-3D pindah ke Ruang A2 jam 13.00.

Pertanyaan mahasiswa: Kapan jadwal UTS?
```

## 2. Output Awal AI & Verifikasi

### Output Awal yang Dihasilkan AI Assistant

Pada rancangan awal dari modul codelab, contoh service AI menggunakan:
- `http.post` ke endpoint `gemini-pro:generateContent` tanpa timeout, tanpa cache,
  dan tanpa pemisahan layer domain/data.
- API key dibaca langsung di service tanpa abstraksi repository maupun batas
  kuota request.
- Tidak ada sanitasi data sensitif (NIK / nomor HP) sebelum prompt dikirim.

### Penyesuaian & Verifikasi Teknis

| Aspek | Output Awal / Contoh Codelab | Implementasi Final (`campus_notify`) | Alasan |
| :--- | :--- | :--- | :--- |
| HTTP Client | `package:http` langsung | `Dio` (sudah tersedia di `pubspec.yaml`) dengan `connectTimeout` 10 dtk & `receiveTimeout` 20 dtk | Menghindari dependensi ganda & mencegah hang saat jaringan lambat |
| Arsitektur | `AiService` tunggal di `lib/ai/` | `domain/` (`ChatMessage`, `AiChatRepository`, `AskCampusAssistant`) + `data/` (`AiChatRepositoryImpl`) + `presentation/` (`AiChatPage`, `aiChatProvider`) | Menjaga dependency rule Minggu 7 (`domain/` steril dari Flutter/Dio) |
| Privasi (PII) | Input user dikirim mentah | `AskCampusAssistant.sanitizePii()` menyensor pola NIK (16 digit) & nomor HP (`08xx`/`+62xx`) | Mencegah kebocoran data sensitif pengguna ke API eksternal |
| Biaya & Kuota | Tidak dibatasi | Cache respons in-memory + batas 20 request/sesi (`maxRequestsPerSession = 20`) | Mengurangi panggilan berulang & mengendalikan biaya API |
| Error & Fallback | `AlertDialog` sederhana tanpa jawaban | `MaterialBanner` ramah + fallback deterministik ke pengumuman lokal (`Fallback Lokal`) | User tetap mendapat informasi relevan meski offline atau API key belum diatur |
| Penyimpanan Key | `FlutterSecureStorage` langsung | `AiChatRepositoryImpl` membungkus `FlutterSecureStorage` + dialog input `obscureText: true` | API key tidak pernah hardcoded di kode sumber maupun log |

## 3. Keputusan per File

| File | Keputusan |
| :--- | :--- |
| `domain/entities/chat_message.dart` | **Tulis sesuai arsitektur** (murni Dart, flag `isFallback`) |
| `domain/repositories/ai_chat_repository.dart` | **Tulis sesuai kontrak Minggu 7** (record `{reply, failure}`, tanpa exception) |
| `domain/usecases/ask_campus_assistant.dart` | **Refactor dari ide AI** (tambah sanitasi PII + fallback lokal deterministik) |
| `data/ai_chat_repository_impl.dart` | **Refactor ke Dio + Cache + Kuota** + `FakeAiChatRepository` untuk demo/test |
| `presentation/providers/ai_chat_providers.dart` | **Riverpod 3 `Notifier`** (terhubung ke `announcementRepositoryProvider`) |
| `presentation/pages/ai_chat_page.dart` | **UI Chat + Banner Offline + Dialog API Key** |
| `test/ask_campus_assistant_test.dart` | **5 unit test** (validasi, sensor PII, sukses, fallback lokal, fallback umum) |
| `test/ai_chat_page_test.dart` | **2 widget test** (balasan AI & tampilan fallback banner) |
