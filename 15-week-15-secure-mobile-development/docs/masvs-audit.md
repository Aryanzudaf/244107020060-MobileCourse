# Pemetaan OWASP MASVS — Minggu 15

Pemetaan ini memakai kategori OWASP MASVS v2 (MASVS-STORAGE, CRYPTO,
AUTH, NETWORK, PLATFORM, CODE, RESILIENCE, PRIVACY). Status hanya diberikan
untuk hal yang benar-benar diperiksa pada sesi ini; verifikasi perangkat,
backend nyata, dan pin produksi belum tersedia.

| Kategori | Kontrol yang diterapkan | Status | Bukti | Sisa risiko / tindak lanjut |
| --- | --- | --- | --- | --- |
| MASVS-STORAGE | Token sesi & API key lewat `flutter_secure_storage` (Keychain/Keystore); backup dimatikan (`allowBackup=false`, `fullBackupContent=false`) | **Sebagian (lokal)** | `SecureSessionStore`, `AiChatRepositoryImpl`, manifest, `verify-artifacts.ps1` | Perangkat belum diuji; belum ada `dataExtractionRules` khusus Android 12+; perangkat root tidak tercakup |
| MASVS-CRYPTO | Memakai penyimpanan kunci platform dan SHA-256 untuk fingerprint pin; tidak ada kriptografi buatan sendiri | **Sebagian (lokal)** | `security_policy.dart`, `crypto` resmi, `network_hardening_io.dart` | Pin sertifikat produksi belum diisi; perlu rotasi/backup pin dan uji TLS nyata |
| MASVS-AUTH | Validasi format email/password di domain; guard rute login; logout membersihkan secure storage | **Sebagian (lokal)** | `Login`, `AuthNotifier`, `widget_test.dart`, `security_test.dart` | Backend masih `AuthRepositoryMock`; tidak ada uji kredensial server, MFA/biometrik, atau rate limit sisi klien |
| MASVS-NETWORK | Hanya HTTPS, allowlist host, tolak userinfo, redirect mati, cleartext diblokir di manifest/network config, ATS iOS tanpa pengecualian | **Sebagian (lokal)** | `SecurityInterceptor`, `hardenDio`, manifest, APK xmltree, test transport | Pin produksi belum aktif; web mengandalkan TLS browser; endpoint kampus nyata belum diuji |
| MASVS-PLATFORM | `FLAG_SECURE` di `MainActivity` + MethodChannel; sanitasi rute push/deep link; komponen export hanya launcher activity | **Sebagian (lokal)** | `MainActivity.kt`, `ScreenProtection`, `safeRoute`, manifest | `FLAG_SECURE` belum diverifikasi di perangkat; belum ada pengujian intent/tapjacking atau UI overlay |
| MASVS-CODE | Format/analyze/test gates; R8/resource shrinking + obfuscation Dart + symbols terpisah; secret scan 0 kandidat | **Sebagian (lokal)** | log gate, `security-checks.ps1`, `verify-artifacts.ps1`, 3 file symbols | Belum ada SCA/CVE scanner, MobSF/SAST, atau review dependency manual; release memakai debug signing |
| MASVS-RESILIENCE | Tidak ada kontrol anti-root/anti-tamper/Play Integrity | **Belum** | — | Dicatat sebagai sisa risiko; sengaja tidak ditambah karena tidak dapat diverifikasi tanpa perangkat/lingkungan distribusi |
| MASVS-PRIVACY | Allowlist event telemetry, redaksi PII, izin minimum, tanpa izin Advertising ID, API key tidak di URL, sanitasi PII prompt AI (Minggu 10) | **Sebagian (lokal)** | `telemetry_service.dart`, `verify-artifacts.ps1`, test API key, test telemetry | Belum ada uji perangkat/dashboard Firebase; pesan error baru di luar pola redaksi perlu ditinjau manual |

## Kesimpulan

Kontrol tingkat kode dan konfigurasi build untuk kebutuhan Minggu 15 sudah
terpasang dan diuji secara lokal. Status keseluruhan belum dapat disebut
"terverifikasi penuh" karena empat prasyarat belum tersedia:

1. sertifikat/endpoint layanan nyata untuk mengisi dan menguji pin SHA-256;
2. perangkat atau emulator Android untuk memverifikasi `FLAG_SECURE`, secure
   storage, dan manifest saat runtime;
3. backend/Auth nyata untuk menguji validasi dan penanganan sesi;
4. keystore produksi serta lingkungan distribusi (Play Console/Firebase).

Detail bukti dan temuan ada di [`security-audit.md`](security-audit.md),
model ancaman di [`threat-model.md`](threat-model.md), dan batasan build di
[`../README.md`](../README.md).
