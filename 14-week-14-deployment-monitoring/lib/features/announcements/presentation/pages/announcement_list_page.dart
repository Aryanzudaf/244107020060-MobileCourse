import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/failures.dart';
import '../../../../core/telemetry/telemetry_providers.dart';
import '../../../../routes.dart';
import '../../domain/entities/announcement.dart';
import '../providers/announcements_providers.dart';

/// `/pengumuman`: daftar + pencarian judul.
///
/// Optimasi Minggu 11:
/// - `ref.watch` diisolasi ke `Consumer` spesifik (`select`) sehingga mengetik
///   di kotak pencarian tidak memicu rebuild `Scaffold` maupun `AppBar`.
/// - Item daftar diekstrak menjadi `_AnnouncementTile` (`const` + `ValueKey`)
///   dan dibungkus `RepaintBoundary`.
class AnnouncementListPage extends ConsumerStatefulWidget {
  const AnnouncementListPage({super.key});

  @override
  ConsumerState<AnnouncementListPage> createState() =>
      _AnnouncementListPageState();
}

class _AnnouncementListPageState extends ConsumerState<AnnouncementListPage> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    ref
        .read(telemetryServiceProvider)
        .logEvent('screen_view', params: {'screen_name': 'announcement_list'});
    _controller = TextEditingController(
      text: ref.read(announcementQueryProvider),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clearQuery() {
    _controller.clear();
    ref.read(announcementQueryProvider.notifier).setQuery('');
  }

  void _onQueryChanged(String value) {
    ref.read(announcementQueryProvider.notifier).setQuery(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cari Pengumuman')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Consumer(
              builder: (context, ref, _) {
                final hasQuery = ref.watch(
                  announcementQueryProvider.select((q) => q.isNotEmpty),
                );
                return TextField(
                  controller: _controller,
                  autofocus: false,
                  decoration: InputDecoration(
                    hintText: 'Cari judul pengumuman…',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: hasQuery
                        ? IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.clear),
                            onPressed: _clearQuery,
                          )
                        : null,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: _onQueryChanged,
                );
              },
            ),
          ),
          const Expanded(child: _AnnouncementListBody()),
        ],
      ),
    );
  }
}

class _AnnouncementListBody extends ConsumerWidget {
  const _AnnouncementListBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(announcementListProvider);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _Message(
        icon: Icons.error_outline,
        title: errorMessage(error),
        action: OutlinedButton(
          onPressed: () => ref.invalidate(announcementListProvider),
          child: const Text('Coba lagi'),
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          final query = ref.read(announcementQueryProvider);
          return _Message(
            icon: Icons.search_off,
            title: 'Tidak ada pengumuman untuk "$query"',
            subtitle: 'Coba kata kunci lain, mis. "jadwal" atau "UTS".',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = items[index];
            return RepaintBoundary(
              key: ValueKey(item.id),
              child: _AnnouncementTile(item: item),
            );
          },
        );
      },
    );
  }
}

class _AnnouncementTile extends StatelessWidget {
  const _AnnouncementTile({required this.item});

  final Announcement item;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(item.title),
      subtitle: Text(item.body, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go(AppRoutes.announcement(item.id)),
    );
  }
}

/// Empty state dan error memakai satu komponen agar konsisten.
class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}
