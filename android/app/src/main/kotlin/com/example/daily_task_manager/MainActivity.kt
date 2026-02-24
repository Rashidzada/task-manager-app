package com.example.daily_task_manager

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val MAINTENANCE_CHANNEL = "daily_task_manager/maintenance"
        private const val NOTIFICATION_PLUGIN_PREFS = "notification_plugin_cache"
        private const val SCHEDULED_NOTIFICATIONS_KEY = "scheduled_notifications"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MAINTENANCE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "clearLegacyNotificationScheduleCache" -> {
                        val cleared = applicationContext
                            .getSharedPreferences(NOTIFICATION_PLUGIN_PREFS, MODE_PRIVATE)
                            .edit()
                            .remove(SCHEDULED_NOTIFICATIONS_KEY)
                            .commit()
                        result.success(cleared)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
