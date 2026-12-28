package com.aryanzudaf.campus_notify

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Activity utama dengan proteksi screenshot/rekaman layar (`FLAG_SECURE`).
 * Channel `campus_notify/security` dipanggil Dart untuk memastikan flag aktif
 * dan dapat diverifikasi ulang dari halaman Pusat Keamanan.
 */
class MainActivity : FlutterActivity() {
    companion object {
        private const val SECURITY_CHANNEL = "campus_notify/security"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setFlags(
            WindowManager.LayoutParams.FLAG_SECURE,
            WindowManager.LayoutParams.FLAG_SECURE,
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SECURITY_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "enableSecureScreen" -> {
                    window.setFlags(
                        WindowManager.LayoutParams.FLAG_SECURE,
                        WindowManager.LayoutParams.FLAG_SECURE,
                    )
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
