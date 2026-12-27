package com.geeby.geeby

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import java.text.NumberFormat
import java.util.Locale

class GeebyDailyWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "geeby_widget_prefs"

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, GeebyDailyWidgetProvider::class.java)
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val safeToday = prefs.getFloat("safeToSpendToday", 0f).toDouble()
            val remaining = prefs.getFloat("remainingBudget", 0f).toDouble()
            val daysLeft = prefs.getInt("daysRemaining", 0)
            val privacyHidden = prefs.getBoolean("privacyHidden", false)
            val isEn = (prefs.getString("localeCode", "ar") ?: "ar") == "en"

            val fmt = NumberFormat.getNumberInstance(Locale.US).apply {
                maximumFractionDigits = 0
            }
            fun money(v: Double): String {
                if (privacyHidden) return "••••"
                val n = fmt.format(v)
                return if (isEn) "EGP $n" else "$n ج.م"
            }

            val views = RemoteViews(context.packageName, R.layout.geeby_daily_widget)
            views.setTextViewText(
                R.id.widget_brand,
                if (isEn) "Geeby" else "جَيْبي"
            )
            views.setTextViewText(
                R.id.widget_title,
                if (isEn) "Safe to Spend Today" else "المتاح تصرفه النهارده"
            )
            views.setTextViewText(R.id.widget_daily_amount, money(safeToday))
            views.setTextViewText(
                R.id.widget_remaining_label,
                if (isEn) "Cycle left • $daysLeft d" else "متبقي بالشهر • $daysLeft يوم"
            )
            views.setTextViewText(R.id.widget_remaining_amount, money(remaining))

            val quickAddIntent = Intent(context, MainActivity::class.java).apply {
                action = Intent.ACTION_VIEW
                putExtra("geeby_action", "quick_add")
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pending = PendingIntent.getActivity(
                context,
                1001,
                quickAddIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pending)
            views.setOnClickPendingIntent(R.id.widget_quick_add_btn, pending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
