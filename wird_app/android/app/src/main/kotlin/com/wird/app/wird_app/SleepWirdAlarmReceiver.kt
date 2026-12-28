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

        private const val PREFS_NAME = "wird_native_prefs"
        private const val KEY_SLEEP_TRIGGER_MILLIS = "sleep_trigger_at_millis"

        fun scheduleSleepReminder(
            context: Context,
            triggerAtMillis: Long,
            snoozeMinutes: Int,
            title: String
        ) {
            val clampedSnooze = snoozeMinutes.coerceIn(5, 30)
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putLong(KEY_SLEEP_TRIGGER_MILLIS, triggerAtMillis)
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

            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    if (alarmManager.canScheduleExactAlarms()) {
                        alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pending)
                    } else {
                        alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pending)
                    }
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pending)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pending)
                }
            } catch (_: SecurityException) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pending)
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pending)
                }
            }
        }

        fun reschedulePersistedReminder(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val triggerAt = prefs.getLong(KEY_SLEEP_TRIGGER_MILLIS, 0L)
            if (triggerAt <= 0L) return
            if (!hasActiveSleepWirdStatic(prefs)) {
                cancelSleepReminder(context)
                return
            }
            val now = System.currentTimeMillis()
            var nextTrigger = triggerAt
            while (nextTrigger <= now + 1000L) {
                nextTrigger += 86_400_000L
            }
            val snooze = prefs.getInt("sleep_snooze_minutes", 10).coerceIn(5, 30)
            val title = prefs.getString("sleep_wird_title", "موعد النوم والسكينة 🌙") ?: "موعد النوم والسكينة 🌙"
            scheduleSleepReminder(context, nextTrigger, snooze, title)
        }

        fun cancelSleepReminder(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().remove(KEY_SLEEP_TRIGGER_MILLIS).apply()

            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            val intent = Intent(context, SleepWirdAlarmReceiver::class.java).apply {
                action = ACTION_SLEEP_NOTIFY
            }
            val flags = PendingIntent.FLAG_NO_CREATE or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            val pending = PendingIntent.getBroadcast(context, NOTIFICATION_ID, intent, flags)
            if (pending != null) {
                alarmManager?.cancel(pending)
                pending.cancel()
            }

            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            nm?.cancel(NOTIFICATION_ID)
        }

        private fun hasActiveSleepWirdStatic(prefs: android.content.SharedPreferences): Boolean {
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
    }

    override fun onReceive(context: Context, intent: Intent) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        when (intent.action) {
            ACTION_SLEEP_IGNORED -> {
                // User swiped away / ignored notification without opening adhkar or closing phone
                if (!hasActiveSleepWirdStatic(prefs) || prefs.getString("sleep_block_confirmed_date", "") == todayStr) {
                    return
                }
                val snooze = prefs.getInt("sleep_snooze_minutes", 10).coerceIn(5, 30)
                val title = prefs.getString("sleep_wird_title", "موعد النوم وأذكار النوم") ?: "موعد النوم وأذكار النوم"
                val nextTrigger = System.currentTimeMillis() + (snooze * 60_000L)
                scheduleSleepReminder(context, nextTrigger, snooze, title)
            }

            ACTION_SLEEP_NOTIFY -> {
                if (!hasActiveSleepWirdStatic(prefs)) {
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

        // Android 12+ compliant direct Activity PendingIntents (no BroadcastReceiver notification trampolines)
        val openAdhkarIntent = Intent(context, MainActivity::class.java).apply {
            action = ACTION_OPEN_SLEEP_ADHKAR
            data = Uri.parse("wird://open_sleep_adhkar")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val openAdhkarPending = PendingIntent.getActivity(context, 98766, openAdhkarIntent, flags)

        val closePhoneIntent = Intent(context, MainActivity::class.java).apply {
            action = ACTION_CLOSE_PHONE_SLEEP
            data = Uri.parse("wird://close_phone_sleep")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val closePhonePending = PendingIntent.getActivity(context, 98767, closePhoneIntent, flags)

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
