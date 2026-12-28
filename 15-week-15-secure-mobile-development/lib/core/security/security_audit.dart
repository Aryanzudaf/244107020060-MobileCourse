/// Status kontrol keamanan yang ditampilkan di Pusat Keamanan.
enum SecurityStatus { aktif, terbatas, belum }

/// Satu kontrol keamanan beserta status dan penjelasan singkat.
class SecurityCheck {
  const SecurityCheck({
    required this.id,
    required this.title,
    required this.detail,
    required this.status,
  });

  final String id;
  final String title;
  final String detail;
  final SecurityStatus status;

  String get statusLabel => switch (status) {
    SecurityStatus.aktif => 'Aktif',
    SecurityStatus.terbatas => 'Terbatas',
    SecurityStatus.belum => 'Belum',
  };
}

/// Audit deterministik berdasarkan runtime + konfigurasi nyata. Tidak
/// mengklaim pin/FLAG_SECURE aktif bila belum terpasang.
List<SecurityCheck> buildSecurityAudit({
  required bool isWeb,
  required bool screenProtectionActive,
  required int configuredPinHosts,
}) {
  return [
    SecurityCheck(
      id: 'storage',
      title: 'Penyimpanan token & API key',
      detail: isWeb
          ? 'Mode demo web memakai memori proses; build perangkat memakai '
                'Keychain/Keystore lewat flutter_secure_storage.'
          : 'Token sesi dan API key disimpan lewat flutter_secure_storage '
                '(Keychain/Keystore), bukan di kode atau log.',
      status: isWeb ? SecurityStatus.terbatas : SecurityStatus.aktif,
    ),
    const SecurityCheck(
      id: 'transport',
      title: 'Enkripsi transport',
      detail:
          'Dio menolak HTTP, membatasi request ke host allowlist, dan '
          'mematikan redirect otomatis.',
      status: SecurityStatus.aktif,
    ),
    SecurityCheck(
      id: 'pinning',
      title: 'Certificate pinning',
      detail: configuredPinHosts > 0
          ? '$configuredPinHosts host memiliki fingerprint SHA-256 pin aktif.'
          : 'Mekanisme siap; isi API_CERT_SHA256 / AI_CERT_SHA256 dengan '
                'fingerprint sertifikat nyata saat rilis.',
      status: configuredPinHosts > 0
          ? SecurityStatus.aktif
          : SecurityStatus.terbatas,
    ),
    SecurityCheck(
      id: 'screen',
      title: 'Proteksi layar (FLAG_SECURE)',
      detail: isWeb
          ? 'FLAG_SECURE hanya tersedia di Android; build web tidak '
                'membutuhkan proteksi screenshot perangkat.'
          : screenProtectionActive
          ? 'FLAG_SECURE aktif sehingga screenshot dan rekaman layar '
                'aplikasi diblokir.'
          : 'Belum aktif; jalankan pemeriksaan ulang di perangkat Android.',
      status: isWeb
          ? SecurityStatus.terbatas
          : screenProtectionActive
          ? SecurityStatus.aktif
          : SecurityStatus.belum,
    ),
    const SecurityCheck(
      id: 'manifest',
      title: 'Hardening manifest Android',
      detail:
          'allowBackup=false, usesCleartextTraffic=false, dan '
          'network_security_config menolak cleartext.',
      status: SecurityStatus.aktif,
    ),
    const SecurityCheck(
      id: 'privacy',
      title: 'Privasi log & validasi input',
      detail:
          'Allowlist event, redaksi PII, validasi email/password/API key, '
          'dan sanitasi rute deep link.',
      status: SecurityStatus.aktif,
    ),
  ];
}
