import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/security/screen_protection.dart';
import 'core/telemetry/firebase_telemetry_service.dart';
import 'core/telemetry/telemetry_error_handlers.dart';
import 'core/telemetry/telemetry_providers.dart';
import 'core/telemetry/telemetry_service.dart';
import 'features/ai_chat/data/ai_chat_repository_impl.dart';
import 'features/ai_chat/presentation/pages/ai_chat_page.dart';
import 'features/ai_chat/presentation/providers/ai_chat_providers.dart';
import 'features/announcements/data/perf_announcement_repository.dart';
import 'features/announcements/presentation/pages/announcement_list_page.dart';
import 'features/announcements/presentation/providers/announcements_providers.dart';
import 'features/announcements/presentation/pages/announcement_page.dart';
import 'features/auth/data/session_store_impl.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/push/data/fake_push_service.dart';
import 'features/push/data/firebase_push_service.dart';
import 'features/push/presentation/pages/home_page.dart';
import 'features/push/presentation/providers/push_providers.dart';
import 'features/security/presentation/pages/security_page.dart';
import 'features/telemetry/presentation/pages/telemetry_page.dart';
import 'routes.dart';

/// Composition root: satu-satunya tempat yang mengenal semua fitur
/// sekaligus (wire provider, rute, dan halaman).
///
/// Firebase guarded init: tanpa `google-services.json` (demo),
/// aplikasi tetap jalan dengan FakePushService.
///
/// Mode demo web (`?demo=`): `login` (belum login), `home`/`banner`
/// (sudah login, token memori + FakePush). `?banner=1` memunculkan
/// banner foreground otomatis untuk screenshot.
///
/// Mode pengukuran performa (`?perf=N`): daftar pengumuman berisi N item
/// sintetis supaya scroll/pencarian membebani UI seperti data nyata.
/// Lihat `docs/performance-report.md`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ScreenProtection.enable();
  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    firebaseReady = true;
  } catch (_) {
    debugPrint('Firebase tidak terkonfigurasi: mode demo.');
  }

  final demo = Uri.base.queryParameters['demo'];
  if (demo == null) {
    // Produksi: pakai Crashlytics/Analytics hanya bila Firebase siap.
    final localTelemetry = LocalTelemetryService();
    final TelemetryService telemetry = firebaseReady
        ? FirebaseTelemetryService(local: localTelemetry)
        : localTelemetry;
    installGlobalErrorHandlers(telemetry);
    // Jalur produksi: WAJIB override `pushServiceProvider`, kalau tidak
    // beranda memanggil provider yang melempar UnimplementedError.
    final push = FirebasePushService();
    String? initialRoute;
    if (firebaseReady) {
      await initLocalNotifications();
      push.listenForeground();
      // Terminated: aplikasi dibuka dari notifikasi -> langsung ke detail.
      initialRoute = await initialRouteFromTerminated();
    }
    runApp(
      ProviderScope(
        overrides: [
          telemetryServiceProvider.overrideWithValue(telemetry),
          pushServiceProvider.overrideWithValue(push),
        ],
        child: CampusNotifyApp(initialRoute: initialRoute),
      ),
    );
    return;
  }
  // Demo/test: selalu telemetry lokal, tidak mengirim ke Firebase.
  final telemetry = LocalTelemetryService();
  installGlobalErrorHandlers(telemetry);
  final store = MemorySessionStore();
  if (demo != 'login') {
    await store.save(access: 'demo-access', refresh: 'demo-refresh');
  }
  final aiError = Uri.base.queryParameters['ai_error'] == '1';
  final perfSize = int.tryParse(Uri.base.queryParameters['perf'] ?? '');
  runApp(
    ProviderScope(
      overrides: [
        telemetryServiceProvider.overrideWithValue(telemetry),
        sessionStoreProvider.overrideWithValue(store),
        pushServiceProvider.overrideWithValue(FakePushService()),
        aiChatRepositoryProvider.overrideWithValue(
          FakeAiChatRepository(simulateError: aiError),
        ),
        if (perfSize != null && perfSize > 0)
          announcementRepositoryProvider.overrideWithValue(
            PerfAnnouncementRepository(size: perfSize),
          ),
      ],
      child: const CampusNotifyApp(),
    ),
  );
}

class CampusNotifyApp extends ConsumerStatefulWidget {
  const CampusNotifyApp({super.key, this.initialRoute});

  /// Rute awal dari notifikasi (state terminated); `null` = beranda.
  final String? initialRoute;

  @override
  ConsumerState<CampusNotifyApp> createState() => _CampusNotifyAppState();
}

class _CampusNotifyAppState extends ConsumerState<CampusNotifyApp> {
  GoRouter? _router;
  bool? _loggedIn;

  @override
  Widget build(BuildContext context) {
    final loggedIn = ref.watch(authStateProvider).value ?? false;
    // Router di-cache: dibuat ulang hanya saat status login berubah,
    // agar state navigasi tidak hilang setiap rebuild.
    if (_router == null || _loggedIn != loggedIn) {
      _loggedIn = loggedIn;
      _router = GoRouter(
        initialLocation: widget.initialRoute ?? AppRoutes.home,
        redirect: (context, state) {
          final goingLogin = state.matchedLocation == AppRoutes.login;
          if (!loggedIn && !goingLogin) return AppRoutes.login;
          if (loggedIn && goingLogin) return AppRoutes.home;
          return null;
        },
        routes: [
          GoRoute(
            path: AppRoutes.login,
            builder: (context, state) => const LoginPage(),
          ),
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => HomePage(
              onLogout: () => ref.read(authStateProvider.notifier).logout(),
            ),
          ),
          GoRoute(
            path: AppRoutes.announcementList,
            builder: (context, state) => const AnnouncementListPage(),
          ),
          GoRoute(
            path: AppRoutes.announcementDetail,
            builder: (context, state) =>
                AnnouncementPage(id: state.pathParameters['id'] ?? ''),
          ),
          GoRoute(
            path: AppRoutes.aiChat,
            builder: (context, state) => const AiChatPage(),
          ),
          GoRoute(
            path: AppRoutes.telemetry,
            builder: (context, state) => const TelemetryPage(),
          ),
          GoRoute(
            path: AppRoutes.security,
            builder: (context, state) => const SecurityPage(),
          ),
        ],
      );
    }

    return MaterialApp.router(
      title: 'Week 7 - Campus Notify',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
    );
  }
}
