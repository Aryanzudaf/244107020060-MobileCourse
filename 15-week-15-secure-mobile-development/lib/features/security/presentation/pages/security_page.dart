import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/security/screen_protection.dart';
import '../../../../core/security/security_audit.dart';
import '../../../../core/security/security_policy.dart';
import '../../../../core/telemetry/telemetry_providers.dart';
import '../../../../routes.dart';

/// `/keamanan`: Pusat Keamanan yang menampilkan kontrol perlindungan nyata
/// dan dapat menjalankan ulang pemeriksaan FLAG_SECURE di perangkat.
class SecurityPage extends ConsumerStatefulWidget {
  const SecurityPage({super.key});

  @override
  ConsumerState<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends ConsumerState<SecurityPage> {
  var _checking = false;

  @override
  void initState() {
    super.initState();
    ref
        .read(telemetryServiceProvider)
        .logEvent('screen_view', params: {'screen_name': 'security'});
  }

  Future<void> _runChecks() async {
    if (_checking) return;
    setState(() => _checking = true);
    await ScreenProtection.enable();
    if (!mounted) return;
    setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    final checks = buildSecurityAudit(
      isWeb: kIsWeb,
      screenProtectionActive: ScreenProtection.enabled,
      configuredPinHosts: SecurityConfig.configuredPinHosts,
    );
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
          onPressed: () => context.go(AppRoutes.home),
        ),
        title: const Text('Pusat Keamanan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Postur keamanan', style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          const Text(
            'Kontrol yang melindungi sesi, data, dan transport aplikasi '
            'kampus.',
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _checking ? null : _runChecks,
            icon: Icon(
              _checking ? Icons.hourglass_top : Icons.verified_user_outlined,
            ),
            label: Text(
              _checking ? 'Memeriksa...' : 'Jalankan ulang pemeriksaan',
            ),
          ),
          const SizedBox(height: 12),
          for (final check in checks) _SecurityCheckCard(check: check),
        ],
      ),
    );
  }
}

class _SecurityCheckCard extends StatelessWidget {
  const _SecurityCheckCard({required this.check});

  final SecurityCheck check;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, color) = switch (check.status) {
      SecurityStatus.aktif => (Icons.verified_user_outlined, scheme.primary),
      SecurityStatus.terbatas => (Icons.shield_outlined, scheme.tertiary),
      SecurityStatus.belum => (Icons.gpp_bad_outlined, scheme.error),
    };

    return Card(
      key: ValueKey('security-check-${check.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(check.title),
        subtitle: Text(check.detail),
        trailing: Chip(
          label: Text(check.statusLabel),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}
