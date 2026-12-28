# Ringkasan Coverage Minggu 12

Dihasilkan dari `coverage/lcov.info` setelah `flutter test --coverage`.

**Total: 627/762 baris tercakup = 82.3%**

| File | Baris tercakup | Total baris | Coverage |
| :--- | ---: | ---: | ---: |
| `lib/features/announcements/data/perf_announcement_repository.dart` | 0 | 14 | 0.0% |
| `lib/features/push/data/firebase_push_service.dart` | 0 | 32 | 0.0% |
| `lib/routes.dart` | 0 | 1 | 0.0% |
| `lib/main.dart` | 25 | 56 | 44.6% |
| `lib/features/auth/data/session_store_impl.dart` | 9 | 19 | 47.4% |
| `lib/features/auth/presentation/providers/auth_providers.dart` | 20 | 29 | 69.0% |
| `lib/features/auth/data/api_errors.dart` | 10 | 14 | 71.4% |
| `lib/features/auth/data/auth_repository_mock.dart` | 10 | 12 | 83.3% |
| `lib/features/ai_chat/presentation/providers/ai_chat_providers.dart` | 47 | 55 | 85.5% |
| `lib/features/auth/presentation/pages/login_page.dart` | 32 | 37 | 86.5% |
| `lib/core/failures.dart` | 7 | 8 | 87.5% |
| `lib/features/push/presentation/providers/push_providers.dart` | 23 | 26 | 88.5% |
| `lib/features/push/presentation/pages/home_page.dart` | 49 | 52 | 94.2% |
| `lib/features/ai_chat/data/ai_chat_repository_impl.dart` | 57 | 60 | 95.0% |
| `lib/features/announcements/presentation/pages/announcement_page.dart` | 20 | 21 | 95.2% |
| `lib/features/ai_chat/presentation/pages/ai_chat_page.dart` | 131 | 137 | 95.6% |
| `lib/features/auth/data/api_client.dart` | 23 | 24 | 95.8% |
| `lib/features/announcements/presentation/pages/announcement_list_page.dart` | 71 | 72 | 98.6% |
| `lib/core/format.dart` | 7 | 7 | 100.0% |
| `lib/features/ai_chat/domain/entities/chat_message.dart` | 1 | 1 | 100.0% |
| `lib/features/ai_chat/domain/usecases/ask_campus_assistant.dart` | 29 | 29 | 100.0% |
| `lib/features/announcements/data/announcement_repository_impl.dart` | 7 | 7 | 100.0% |
| `lib/features/announcements/domain/entities/announcement.dart` | 1 | 1 | 100.0% |
| `lib/features/announcements/domain/usecases/get_announcement.dart` | 5 | 5 | 100.0% |
| `lib/features/announcements/domain/usecases/search_announcements.dart` | 6 | 6 | 100.0% |
| `lib/features/announcements/presentation/providers/announcements_providers.dart` | 20 | 20 | 100.0% |
| `lib/features/auth/domain/entities/auth_session.dart` | 1 | 1 | 100.0% |
| `lib/features/auth/domain/usecases/login.dart` | 5 | 5 | 100.0% |
| `lib/features/push/data/fake_push_service.dart` | 11 | 11 | 100.0% |

Catatan: coverage mengukur baris yang dieksekusi, bukan jaminan semua
perilaku diperiksa. File dengan 0% (`firebase_push_service.dart`,
`perf_announcement_repository.dart`) bergantung pada Firebase/perangkat
atau hanya dipakai mode demo performa; lihat `testing-report.md`.
