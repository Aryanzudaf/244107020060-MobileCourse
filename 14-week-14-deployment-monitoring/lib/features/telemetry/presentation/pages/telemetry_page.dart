import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/telemetry/telemetry_providers.dart';
import '../../../../core/telemetry/telemetry_service.dart';

/// Halaman demo monitoring lokal. Tidak mengirim data ke Firebase; hanya
/// menampilkan event/error yang sudah disamarkan di memori perangkat.
class TelemetryPage extends ConsumerStatefulWidget {
  const TelemetryPage({super.key});

  @override
  ConsumerState<TelemetryPage> createState() => _TelemetryPageState();
}

class _TelemetryPageState extends ConsumerState<TelemetryPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref
          .read(telemetryServiceProvider)
          .logEvent('screen_view', params: {'screen_name': 'telemetry'});
      setState(() {});
    });
  }

  Future<void> _showBetaFeedback() async {
    final service = ref.read(telemetryServiceProvider);
    final screens = <String, String>{
      'home': 'Beranda',
      'announcement_list': 'Daftar pengumuman',
      'ai_chat': 'Asisten AI',
    };
    final screen = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Umpan balik beta'),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Text(
              'Pilih layar yang paling perlu ditinjau tester. Hanya nama '
              'layar yang dicatat; jangan kirim email, token, atau isi chat.',
            ),
          ),
          for (final entry in screens.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(entry.key),
              child: Text(entry.value),
            ),
        ],
      ),
    );
    if (screen == null) return;
    service.logEvent('beta_feedback_sent', params: {'screen_name': screen});
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(telemetryServiceProvider);
    final events = service.records.whereType<TelemetryEvent>().toList();
    final errors = service.records.whereType<TelemetryError>().toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Telemetry Lokal')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Demo lokal Minggu 14. Di mode demo data hanya disimpan di '
                'memori perangkat dan tidak dikirim ke Crashlytics/Analytics. '
                'Pada build dengan Firebase terkonfigurasi, hanya event yang '
                'lolos allowlist dan error yang sudah disamarkan yang '
                'diteruskan. Gunakan halaman ini untuk verifikasi.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () {
                  service.logEvent(
                    'screen_view',
                    params: {'screen_name': 'home'},
                  );
                  setState(() {});
                },
                icon: const Icon(Icons.add_chart_outlined),
                label: const Text('Catat screen_view home'),
              ),
              OutlinedButton.icon(
                onPressed: _showBetaFeedback,
                icon: const Icon(Icons.feedback_outlined),
                label: const Text('Kirim umpan balik beta'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  service.recordError(
                    StateError(
                      'Uji error: email a@b.c, password=rahasia123, '
                      'HP +6281234567890, NIK 3507123456789012, '
                      'URL https://private.test/?key=abc',
                    ),
                    StackTrace.current,
                    context: 'demo_telemetry',
                  );
                  setState(() {});
                },
                icon: const Icon(Icons.bug_report_outlined),
                label: const Text('Simulasikan error non-fatal'),
              ),
              TextButton.icon(
                onPressed: () {
                  service.clear();
                  setState(() {});
                },
                icon: const Icon(Icons.clear_all),
                label: const Text('Bersihkan'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Event (${events.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (events.isEmpty)
            const ListTile(title: Text('Belum ada event yang dicatat.'))
          else
            for (final event in events)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.analytics_outlined),
                  title: Text(event.name),
                  subtitle: Text(event.params.toString()),
                ),
              ),
          const SizedBox(height: 16),
          Text(
            'Error (${errors.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (errors.isEmpty)
            const ListTile(title: Text('Belum ada error yang dicatat.'))
          else
            for (final error in errors)
              Card(
                child: ListTile(
                  leading: Icon(
                    error.fatal
                        ? Icons.error_outline
                        : Icons.warning_amber_outlined,
                    color: error.fatal
                        ? Theme.of(context).colorScheme.error
                        : null,
                  ),
                  title: Text(error.fatal ? 'Fatal' : 'Non-fatal'),
                  subtitle: SelectableText(
                    '${error.context ?? '-'}\n${error.summary}',
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
