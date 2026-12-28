import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Mengaktifkan `FLAG_SECURE` di Activity Android agar screenshot/rekaman
/// layar aplikasi sensitif diblokir. Di web/test method channel tidak ada,
/// sehingga pemanggilan gagal dengan aman dan status tetap `false`.
abstract final class ScreenProtection {
  static const MethodChannel _channel = MethodChannel('campus_notify/security');

  static bool _enabled = false;
  static bool get enabled => _enabled;

  @visibleForTesting
  static void resetForTest() {
    _enabled = false;
  }

  static Future<bool> enable() async {
    if (kIsWeb) return false;
    try {
      final result = await _channel.invokeMethod<bool>('enableSecureScreen');
      _enabled = result ?? false;
      return _enabled;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
