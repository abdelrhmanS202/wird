package com.wird.app.wird_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.util.Log
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class SebhaWidgetProvider : HomeWidgetProvider() {

    companion object {
        private const val TAG = "SebhaWidgetProvider"
        const val ACTION_TAP_SEBHA = "com.wird.app.ACTION_TAP_SEBHA"
        private const val MILESTONE_CHANNEL_ID = "wird_tasbih_milestone_channel"
        private const val MILESTONE_TARGET = 500

        private val BEAD_ARCS = intArrayOf(
            R.drawable.widget_sebha_arc_0,
            R.drawable.widget_sebha_arc_1,
            R.drawable.widget_sebha_arc_2,
            R.drawable.widget_sebha_arc_3,
            R.drawable.widget_sebha_arc_4,
            R.drawable.widget_sebha_arc_5,
            R.drawable.widget_sebha_arc_6
        )

        fun handleInstantSebhaTap(context: Context) {
            try {
                val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
                val widgetPrefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
                val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

                val savedDate = flutterPrefs.getString("flutter.DAILY_TASBEEH_DATE", "") ?: ""
                val isNewDay = savedDate != todayStr

                var currentCount = if (isNewDay) 0 else getIntValue(widgetPrefs, "sebha_round_count")
                var dailyTotal = if (isNewDay) 0 else getIntValue(widgetPrefs, "sebha_daily_total")

                currentCount += 1
                dailyTotal += 1

                if (currentCount > 100) {
                    currentCount = 1
                }

                widgetPrefs.edit()
                    .putInt("sebha_round_count", currentCount)
                    .putInt("sebha_daily_total", dailyTotal)
                    .apply()

                // Flutter shared_preferences stores integer values as Long on Android
                flutterPrefs.edit()
                    .putLong("flutter.DAILY_TASBEEH_COUNT", dailyTotal.toLong())
                    .putString("flutter.DAILY_TASBEEH_DATE", todayStr)
                    .putBoolean("flutter.SEBHA_DIRTY_SYNC", true)
                    .apply()

                // Partial update only (does NOT recreate ViewFlipper or re-register PendingIntents)
                val partialViews = RemoteViews(context.packageName, R.layout.sebha_widget_layout).apply {
                    setTextViewText(R.id.sebha_counter_number, currentCount.toString())
                    setTextViewText(R.id.sebha_daily_total_text, formatDailyFooter(dailyTotal))
                    val arcIndex = Math.abs(currentCount) % BEAD_ARCS.size
                    setImageViewResource(R.id.sebha_bead_arc, BEAD_ARCS[arcIndex])
                }

                val appWidgetManager = AppWidgetManager.getInstance(context)
                val thisWidget = ComponentName(context, SebhaWidgetProvider::class.java)
                val allWidgetIds = appWidgetManager.getAppWidgetIds(thisWidget)
                allWidgetIds.forEach { id ->
                    appWidgetManager.partiallyUpdateAppWidget(id, partialViews)
                }

                // Celebrate 500 tasbih milestone once per day
                if (dailyTotal >= MILESTONE_TARGET) {
                    val notifiedDate = flutterPrefs.getString("flutter.SEBHA_500_NOTIFIED_DATE", "") ?: ""
                    if (notifiedDate != todayStr) {
                        flutterPrefs.edit()
                            .putString("flutter.SEBHA_500_NOTIFIED_DATE", todayStr)
                            .apply()
                        showMilestoneNotification(context, dailyTotal)
                    }
                }
            } catch (e: Exception) {
                Log.e(TAG, "Error in handleInstantSebhaTap", e)
            }
        }

        private fun formatDailyFooter(dailyTotal: Int): String {
            return if (dailyTotal >= MILESTONE_TARGET) {
                "اليوم: $dailyTotal ✓ بارك الله فيك"
            } else {
                "اليوم: $dailyTotal / $MILESTONE_TARGET"
            }
        }

        private fun showMilestoneNotification(context: Context, total: Int) {
            try {
                val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val channel = NotificationChannel(
                        MILESTONE_CHANNEL_ID,
                        "إنجازات التسبيح",
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        description = "رسائل تهنئة عند إتمام هدف التسبيح اليومي"
                    }
                    manager.createNotificationChannel(channel)
                }

                val launchIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("wird://open_sebha")
                )

                val notification = NotificationCompat.Builder(context, MILESTONE_CHANNEL_ID)
                    .setSmallIcon(R.mipmap.ic_launcher)
                    .setContentTitle("ما شاء الله! أتممت $total تسبيحة اليوم")
                    .setContentText("بارك الله فيك، استمر ولا تنسَ ذكر الله: أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ")
                    .setStyle(
                        NotificationCompat.BigTextStyle()
                            .bigText("بارك الله فيك، استمر ولا تنسَ ذكر الله! تم تسجيل إنجازك اليومي ($total تسبيحة) في حسابك.")
                    )
                    .setPriority(NotificationCompat.PRIORITY_HIGH)
                    .setAutoCancel(true)
                    .setContentIntent(launchIntent)
                    .build()

                manager.notify(5001, notification)
            } catch (e: Exception) {
                Log.e(TAG, "Failed to show 500-tasbih milestone notification", e)
            }
        }

        private fun getIntValue(prefs: SharedPreferences, key: String): Int {
            return when (val v = prefs.all[key]) {
                is Int -> v
                is Long -> v.toInt()
                is Number -> v.toInt()
                is String -> v.toIntOrNull() ?: 0
                else -> 0
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            try {
                val views = buildRemoteViews(context, widgetData)
                appWidgetManager.updateAppWidget(widgetId, views)
            } catch (e: Exception) {
                Log.e(TAG, "Error updating Sebha widget #$widgetId", e)
            }
        }
    }

    private fun buildRemoteViews(context: Context, widgetData: SharedPreferences): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.sebha_widget_layout)

        val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val savedDate = flutterPrefs.getString("flutter.DAILY_TASBEEH_DATE", "") ?: ""
        val isToday = savedDate == todayStr

        val counter = if (isToday) getIntValue(widgetData, "sebha_round_count") else 0
        val dailyTotal = if (isToday) getIntValue(widgetData, "sebha_daily_total") else 0

        views.setTextViewText(R.id.sebha_counter_number, counter.toString())
        views.setTextViewText(R.id.sebha_daily_total_text, formatDailyFooter(dailyTotal))

        val arcIndex = Math.abs(counter) % BEAD_ARCS.size
        views.setImageViewResource(R.id.sebha_bead_arc, BEAD_ARCS[arcIndex])

        // Route widget tap through non-exported InternalWidgetActionReceiver
        val tapIntent = Intent(context, InternalWidgetActionReceiver::class.java).apply {
            action = ACTION_TAP_SEBHA
        }
        val flags = if (Build.VERSION.SDK_INT >= 23) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val tapPendingIntent = PendingIntent.getBroadcast(context, 4444, tapIntent, flags)
        views.setOnClickPendingIntent(R.id.sebha_widget_root, tapPendingIntent)

        val launchIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("wird://open_sebha")
        )
        views.setOnClickPendingIntent(R.id.sebha_footer_card, launchIntent)

        return views
    }
}
