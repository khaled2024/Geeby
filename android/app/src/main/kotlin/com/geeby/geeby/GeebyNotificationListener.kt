package com.geeby.geeby

import android.app.Notification
import android.os.Handler
import android.os.Looper
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import io.flutter.plugin.common.EventChannel

class GeebyNotificationListener : NotificationListenerService() {

    companion object {
        @Volatile
        var eventSink: EventChannel.EventSink? = null

        private val mainHandler = Handler(Looper.getMainLooper())

        // Privacy-first whitelist: Egyptian banking, InstaPay, wallet apps,
        // plus SMS apps ONLY when message contains currency/bank keywords.
        val allowedPackages = setOf(
            "com.egyptianbanks.instapay",
            "com.nbe.alahlymobile",
            "com.cib.cibmobile",
            "com.banquemisr.bmOnline",
            "com.qnb.egypt",
            "com.alexbank.mobile",
            "com.vodafone.anavodafone",
            "com.telda.app",
            "com.fawry.myfawry"
        )

        val smsPackages = setOf(
            "com.google.android.apps.messaging",
            "com.samsung.android.messaging",
            "com.android.mms"
        )

        private val financialSmsKeywords = listOf(
            "egp", "ج.م", "جنيه", "instapay", "انستاباي",
            "debited", "credited", "تم خصم", "تم ايداع", "تم إيداع", "تم تحويل"
        )
    }

    private lateinit var queueDb: NotificationQueueDb

    override fun onCreate() {
        super.onCreate()
        queueDb = NotificationQueueDb(applicationContext)
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val pkg = sbn.packageName ?: return
        val isBankApp = allowedPackages.contains(pkg)
        val isSmsApp = smsPackages.contains(pkg)
        if (!isBankApp && !isSmsApp) return

        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim()
        val normalText = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim()
        val body = if (!bigText.isNullOrEmpty()) bigText else normalText.orEmpty()

        if (body.isEmpty()) return

        // For SMS apps, strictly ignore personal messages without financial keywords
        if (isSmsApp) {
            val lower = "$title $body".lowercase()
            if (financialSmsKeywords.none { lower.contains(it) }) return
        }

        val timestampMs = sbn.postTime
        val activeSink = eventSink

        if (activeSink != null) {
            val payload = mapOf(
                "packageName" to pkg,
                "title" to title,
                "text" to body,
                "timestampMs" to timestampMs
            )
            mainHandler.post {
                activeSink.success(payload)
            }
        } else {
            // App is closed/backgrounded: store locally in native queue to drain on next launch.
            queueDb.enqueue(pkg, title, body, timestampMs)
        }
    }
}
