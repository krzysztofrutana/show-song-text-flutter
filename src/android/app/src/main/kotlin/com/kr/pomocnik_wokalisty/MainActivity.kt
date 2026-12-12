package com.kr.pomocnik_wokalisty

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "pomocnik_wokalisty/recording_service",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    requestNotificationPermission()
                    try {
                        RecordingForegroundService.start(this)
                        result.success(true)
                    } catch (e: Exception) {
                        // E.g. not allowed to start from the background - the
                        // take still records while the app stays visible.
                        result.success(false)
                    }
                }
                "stop" -> {
                    RecordingForegroundService.stop(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "pomocnik_wokalisty/app_settings",
        ).setMethodCallHandler { call, result ->
            if (call.method == "open") {
                // The app's page in system settings - permissions are there.
                startActivity(
                    Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", packageName, null),
                    ),
                )
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        // The Flutter recorder ends with the activity.
        RecordingForegroundService.stop(this)
        super.onDestroy()
    }

    /** Without it, Android 13+ hides the "recording" notification (the
     *  service still runs). Asked once, when the first take starts. */
    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) return
        val prefs = getPreferences(MODE_PRIVATE)
        if (prefs.getBoolean(ASKED_NOTIFICATIONS, false)) return
        prefs.edit().putBoolean(ASKED_NOTIFICATIONS, true).apply()
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 0)
    }

    private companion object {
        const val ASKED_NOTIFICATIONS = "asked_notification_permission"
    }
}
