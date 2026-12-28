import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/telemetry/telemetry_providers.dart';
import '../../../../routes.dart';
import '../providers/push_providers.dart';

/// `/`: token terpotong, izin, topik + banner foreground (klik -> deep link).
///
/// Optimasi Minggu 11:
/// - `pushUiProvider` di-watch secara granular menggunakan `.select(...)` di
///   sub-widget terpisah agar perubahan banner tidak me-rebuild kartu status
///   maupun tombol navigasi statis (`_HomeActionButtons`).
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key, required this.onLogout});

  final VoidCallback onLogout;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  @override
  void initState() {
    super.initState();
    ref
        .read(telemetryServiceProvider)
        .logEvent('screen_view', params: {'screen_name': 'home'});
    Future.microtask(() => ref.read(pushUiProvider.notifier).setup());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengumuman Kampus'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_outlined),
            tooltip: 'Keluar',
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _ForegroundBannerSection(),
          _PushStatusSection(),
          SizedBox(height: 8),
          _HomeActionButtons(),
        ],
      ),
    );
  }
}

class _ForegroundBannerSection extends ConsumerWidget {
  const _ForegroundBannerSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banner = ref.watch(pushUiProvider.select((s) => s.banner));
    if (banner == null) return const SizedBox.shrink();

    final bannerRoute = ref.read(pushUiProvider).bannerRoute;
    return RepaintBoundary(
      child: Card(
        color: Theme.of(context).colorScheme.primaryContainer,
        child: ListTile(
          leading: const Icon(Icons.notifications_active_outlined),
          title: Text(banner),
          subtitle: const Text('Ketuk untuk membuka pengumuman.'),
          onTap: () {
            ref.read(pushUiProvider.notifier).dismissBanner();
            context.go(bannerRoute ?? AppRoutes.announcement('3'));
          },
        ),
      ),
    );
  }
}

class _PushStatusSection extends ConsumerWidget {
  const _PushStatusSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokenPreview = ref.watch(
      pushUiProvider.select((s) => s.tokenPreview),
    );
    final permission = ref.watch(pushUiProvider.select((s) => s.permission));
    final topic = ref.watch(pushUiProvider.select((s) => s.topic));

    return Column(
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.key_outlined),
            title: const Text('Token perangkat'),
            subtitle: Text(tokenPreview),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.verified_outlined),
            title: const Text('Izin notifikasi'),
            subtitle: Text(permission),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.topic_outlined),
            title: const Text('Topik'),
            subtitle: Text(topic),
          ),
        ),
      ],
    );
  }
}

class _HomeActionButtons extends StatelessWidget {
  const _HomeActionButtons();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: () => context.go(AppRoutes.announcement('3')),
          child: const Text('Buka pengumuman 3'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => context.go(AppRoutes.announcementList),
          icon: const Icon(Icons.search),
          label: const Text('Cari pengumuman'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => context.go(AppRoutes.aiChat),
          icon: const Icon(Icons.smart_toy_outlined),
          label: const Text('Tanya Asisten AI'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => context.go(AppRoutes.telemetry),
          icon: const Icon(Icons.monitor_heart_outlined),
          label: const Text('Telemetri Lokal'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => context.go(AppRoutes.security),
          icon: const Icon(Icons.verified_user_outlined),
          label: const Text('Pusat Keamanan'),
        ),
      ],
    );
  }
}
