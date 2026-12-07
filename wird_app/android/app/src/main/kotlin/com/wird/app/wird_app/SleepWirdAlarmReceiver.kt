package com.wird.app.wird_app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class SleepWirdAlarmReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_SLEEP_NOTIFY = "com.wird.app.ACTION_SLEEP_NOTIFY"
        const val ACTION_OPEN_SLEEP_ADHKAR = "com.wird.app.ACTION_OPEN_SLEEP_ADHKAR"
        const val ACTION_CLOSE_PHONE_SLEEP = "com.wird.app.ACTION_CLOSE_PHONE_SLEEP"
        const val ACTION_SLEEP_IGNORED = "com.wird.app.ACTION_SLEEP_IGNORED"
        const val CHANNEL_ID = "wird_sleep_reminder_channel_v2"
        const val NOTIFICATION_ID = 98765

        fun scheduleSleepReminder(
            context: Context,
            triggerAtMillis: Long,
            snoozeMinutes: Int,
            title: String
        ) {
            val clampedSnooze = snoozeMinutes.coerceIn(5, 30)
            val prefs = context.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
            prefs.edit()
                .putInt("sleep_snooze_minutes", clampedSnooze)
                .putString("sleep_wird_title", title)
                .apply()

            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(context, SleepWirdAlarmReceiver::class.java).apply {
                action = ACTION_SLEEP_NOTIFY
                putExtra("snooze_minutes", clampedSnooze)
                putExtra("title", title)
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            val pending = PendingIntent.getBroadcast(context, NOTIFICATION_ID, intent, flags)

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pending)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pending)
            }
        }

        fun cancelSleepReminder(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            val intent = Intent(context, SleepWirdAlarmReceiver::class.java).apply {
                action = ACTION_SLEEP_NOTIFY
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            val pending = PendingIntent.getBroadcast(context, NOTIFICATION_ID, intent, flags)
            alarmManager?.cancel(pending)

            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            nm?.cancel(NOTIFICATION_ID)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        val prefs = context.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
        val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        when (intent.action) {
            ACTION_OPEN_SLEEP_ADHKAR -> {
                nm?.cancel(NOTIFICATION_ID)
                WirdAlarmReceiver.stopAlarm()
                cancelSleepReminder(context)

                val openIntent = Intent(context, MainActivity::class.java).apply {
                    action = Intent.ACTION_VIEW
                    data = Uri.parse("wird://open_sleep_adhkar")
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                }
                context.startActivity(openIntent)
            }

            ACTION_CLOSE_PHONE_SLEEP -> {
                nm?.cancel(NOTIFICATION_ID)
                WirdAlarmReceiver.stopAlarm()
                cancelSleepReminder(context)

                prefs.edit()
                    .putString("sleep_block_confirmed_date", todayStr)
                    .apply()

                try {
                    val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_HOME)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    context.startActivity(homeIntent)
                } catch (_: Exception) {}
            }

            ACTION_SLEEP_IGNORED -> {
                // User swiped away / ignored notification without opening adhkar or closing phone
                if (!hasActiveSleepWird(prefs) || prefs.getString("sleep_block_confirmed_date", "") == todayStr) {
                    return
                }
                val snooze = prefs.getInt("sleep_snooze_minutes", 10).coerceIn(5, 30)
                val title = prefs.getString("sleep_wird_title", "موعد النوم وأذكار النوم") ?: "موعد النوم وأذكار النوم"
                val nextTrigger = System.currentTimeMillis() + (snooze * 60_000L)
                scheduleSleepReminder(context, nextTrigger, snooze, title)
            }

            ACTION_SLEEP_NOTIFY -> {
                if (!hasActiveSleepWird(prefs)) {
                    cancelSleepReminder(context)
                    return
                }
                if (prefs.getString("sleep_block_confirmed_date", "") == todayStr) {
                    return
                }
                val snooze = intent.getIntExtra("snooze_minutes", prefs.getInt("sleep_snooze_minutes", 10)).coerceIn(5, 30)
                val title = intent.getStringExtra("title")
                    ?: prefs.getString("sleep_wird_title", "موعد النوم والسكينة 🌙")
                    ?: "موعد النوم والسكينة 🌙"
                showSleepNotification(context, title, snooze)
            }
        }
    }

    private fun hasActiveSleepWird(prefs: android.content.SharedPreferences): Boolean {
        val raw = prefs.getString("wird_windows_json", null) ?: return false
        return try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                if (obj.optString("type") == "sleep" && !obj.optBoolean("isCompletedToday", false)) {
                    return true
                }
            }
            false
        } catch (_: Exception) {
            false
        }
    }

    private fun showSleepNotification(context: Context, title: String, snoozeMinutes: Int) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "تنبيهات ورد النوم",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "تنبيهات ورد النوم التفاعلية مع أذكار النوم وإغلاق الهاتف"
                enableVibration(true)
            }
            nm.createNotificationChannel(channel)
        }

        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)

        val openAdhkarIntent = Intent(context, SleepWirdAlarmReceiver::class.java).apply {
            action = ACTION_OPEN_SLEEP_ADHKAR
        }
        val openAdhkarPending = PendingIntent.getBroadcast(context, 98766, openAdhkarIntent, flags)

        val closePhoneIntent = Intent(context, SleepWirdAlarmReceiver::class.java).apply {
            action = ACTION_CLOSE_PHONE_SLEEP
        }
        val closePhonePending = PendingIntent.getBroadcast(context, 98767, closePhoneIntent, flags)

        val ignoredIntent = Intent(context, SleepWirdAlarmReceiver::class.java).apply {
            action = ACTION_SLEEP_IGNORED
        }
        val ignoredPending = PendingIntent.getBroadcast(context, 98768, ignoredIntent, flags)

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText("اختر فتح أذكار النوم أو إغلاق الهاتف لتفعيل الحماية (يُعاد التذكير كل $snoozeMinutes د عند التجاهل)")
            .setStyle(
                NotificationCompat.BigTextStyle().bigText(
                    "حان موعد نومك المبارك 🌙\nاضغط «فتح أذكار النوم» للقراءة أو «إغلاق الهاتف» لتفعيل حظر المشتتات. إذا تجاهلت التنبيه فسيُعاد تذكيرك كل $snoozeMinutes دقيقة."
                )
            )
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setAutoCancel(true)
            .setContentIntent(openAdhkarPending)
            .setDeleteIntent(ignoredPending)
            .addAction(0, "فتح أذكار النوم 📿", openAdhkarPending)
            .addAction(0, "إغلاق الهاتف 🛌", closePhonePending)
            .build()

        nm.notify(NOTIFICATION_ID, notification)
    }
}
