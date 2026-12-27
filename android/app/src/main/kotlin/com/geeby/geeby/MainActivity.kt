package com.geeby.geeby

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val methodChannelName = "com.geeby/ingestion"
    private val eventChannelName = "com.geeby/ingestion_stream"
    private var pendingShortcutAction: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractShortcutAction(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        extractShortcutAction(intent)
    }

    private fun extractShortcutAction(intent: Intent?) {
        if (intent == null) return
        val extra = intent.getStringExtra("geeby_action")
        if (!extra.isNullOrBlank()) {
            pendingShortcutAction = extra
            return
        }
        val host = intent.data?.host?.lowercase()
        if (host == "quick-add" || host == "quick_add") {
            pendingShortcutAction = "quick_add"
        } else if (host == "paste-sms" || host == "paste_sms") {
            pendingShortcutAction = "paste_sms"
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val queueDb = NotificationQueueDb(applicationContext)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isNotificationAccessGranted" -> {
                        result.success(isNotificationServiceEnabled())
                    }
                    "openNotificationAccessSettings" -> {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    "isBatteryOptimizationIgnored" -> {
                        result.success(isIgnoringBatteryOptimizations())
                    }
                    "openBatteryOptimizationSettings" -> {
                        openBatterySettings()
                        result.success(true)
                    }
                    "drainPendingNotifications" -> {
                        result.success(queueDb.drainAll())
                    }
                    "consumePendingShortcutAction" -> {
                        val action = pendingShortcutAction
                        pendingShortcutAction = null
                        result.success(action)
                    }
                    "updateHomeWidget" -> {
                        val args = call.arguments as? Map<*, *>
                        if (args != null) {
                            val prefs = applicationContext.getSharedPreferences(
                                GeebyDailyWidgetProvider.PREFS_NAME,
                                Context.MODE_PRIVATE
                            )
                            prefs.edit()
                                .putFloat(
                                    "safeToSpendToday",
                                    (args["safeToSpendToday"] as? Number)?.toFloat() ?: 0f
                                )
                                .putFloat(
                                    "remainingBudget",
                                    (args["remainingBudget"] as? Number)?.toFloat() ?: 0f
                                )
                                .putInt(
                                    "daysRemaining",
                                    (args["daysRemaining"] as? Number)?.toInt() ?: 0
                                )
                                .putBoolean(
                                    "privacyHidden",
                                    args["privacyHidden"] as? Boolean ?: false
                                )
                                .putString(
                                    "localeCode",
                                    args["localeCode"] as? String ?: "ar"
                                )
                                .apply()
                            GeebyDailyWidgetProvider.refreshAll(applicationContext)
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    GeebyNotificationListener.eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    GeebyNotificationListener.eventSink = null
                }
            })
    }

    private fun isNotificationServiceEnabled(): Boolean {
        val cn = ComponentName(this, GeebyNotificationListener::class.java)
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
        return flat != null && flat.contains(cn.flattenToString())
    }

    private fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(packageName)
    }

    private fun openBatterySettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
            } catch (_: Exception) {
                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            }
        }
    }
}
