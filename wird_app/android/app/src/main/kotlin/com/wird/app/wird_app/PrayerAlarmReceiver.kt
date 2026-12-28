package com.wird.app.wird_app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject

/**
 * Native AlarmManager receiver for Prayer Adhan and Pre-Prayer Takbira/alerts.
 * Schedules exact wakeups, survives reboots/time changes, auto-rolls over +24h,
 * and launches PrayerAudioService (ForegroundService) so long Adhans never get killed.
 */
class PrayerAlarmReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_PRAYER_ALARM = "com.wird.app.ACTION_PRAYER_ALARM"
        const val ACTION_STOP_PRAYER_AUDIO = "com.wird.app.ACTION_STOP_PRAYER_AUDIO"

        private const val PREFS_NAME = "wird_native_prefs"
        private const val KEY_ALARMS_JSON = "scheduled_prayer_alarms_json"

        private val ALL_ALARM_IDS = listOf(
            101, 102, 103, 104, 105,       // Exact prayer Adhan IDs
            1101, 1102, 1103, 1104, 1105   // Pre-prayer alert IDs
        )

        fun saveSoundConfigs(
            context: Context,
            azanSoundPath: String?,
            azanFallbackRaw: String,
            azanSoundMode: String,
            fajrAzanSoundPath: String?,
            fajrAzanFallbackRaw: String = "azan",
            fajrAzanSoundMode: String = "audio",
            preSoundPath: String?,
            preFallbackRaw: String,
            preSoundMode: String,
            fajrPreSoundPath: String? = null,
            fajrPreFallbackRaw: String = "fagr",
            fajrPreSoundMode: String = "audio"
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString("prayer_azan_sound_path", azanSoundPath ?: "")
                .putString("prayer_azan_fallback_raw", azanFallbackRaw)
                .putString("prayer_azan_sound_mode", azanSoundMode)
                .putString("prayer_fajr_azan_sound_path", fajrAzanSoundPath ?: "")
                .putString("prayer_fajr_azan_fallback_raw", fajrAzanFallbackRaw)
                .putString("prayer_fajr_azan_sound_mode", fajrAzanSoundMode)
                .putString("prayer_pre_sound_path", preSoundPath ?: "")
                .putString("prayer_pre_fallback_raw", preFallbackRaw)
                .putString("prayer_pre_sound_mode", preSoundMode)
                .putString("prayer_fajr_pre_sound_path", fajrPreSoundPath ?: "")
                .putString("prayer_fajr_pre_fallback_raw", fajrPreFallbackRaw)
                .putString("prayer_fajr_pre_sound_mode", fajrPreSoundMode)
                .apply()
        }

        fun scheduleAll(context: Context, alarms: List<Map<String, Any>>) {
            cancelAll(context)

            val jsonArray = JSONArray()
            for (item in alarms) {
                val obj = JSONObject()
                obj.put("id", (item["id"] as? Number)?.toInt() ?: continue)
                obj.put("triggerAtMillis", (item["triggerAtMillis"] as? Number)?.toLong() ?: continue)
                obj.put("prayerKey", item["prayerKey"] as? String ?: "")
                obj.put("prayerName", item["prayerName"] as? String ?: "الصلاة")
                obj.put("city", item["city"] as? String ?: "")
                obj.put("isPreAlert", item["isPreAlert"] as? Boolean ?: false)
                obj.put("preMinutes", (item["preMinutes"] as? Number)?.toInt() ?: 15)
                jsonArray.put(obj)
            }

            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().putString(KEY_ALARMS_JSON, jsonArray.toString()).apply()

            scheduleFromJsonArray(context, jsonArray)
        }

        fun cancelAll(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

            val idsToCancel = mutableSetOf<Int>()
            idsToCancel.addAll(ALL_ALARM_IDS)

            val raw = prefs.getString(KEY_ALARMS_JSON, null)
            if (!raw.isNullOrEmpty()) {
                runCatching {
                    val arr = JSONArray(raw)
                    for (i in 0 until arr.length()) {
                        val id = arr.optJSONObject(i)?.optInt("id", -1) ?: -1
                        if (id >= 0) idsToCancel.add(id)
                    }
                }
            }

            val flags = PendingIntent.FLAG_NO_CREATE or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            for (id in idsToCancel) {
                val intent = Intent(context, PrayerAlarmReceiver::class.java).apply {
                    action = ACTION_PRAYER_ALARM
                }
                val existing = PendingIntent.getBroadcast(context, id, intent, flags)
                if (existing != null) {
                    alarmManager?.cancel(existing)
                    existing.cancel()
                }
            }
            prefs.edit().remove(KEY_ALARMS_JSON).apply()
        }

        fun reschedulePersistedAlarms(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_ALARMS_JSON, null) ?: return
            try {
                val arr = JSONArray(raw)
                scheduleFromJsonArray(context, arr)
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }

        private fun scheduleFromJsonArray(context: Context, arr: JSONArray) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val now = System.currentTimeMillis()
            var updated = false

            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val id = obj.optInt("id", -1)
                if (id < 0) continue

                var triggerAt = obj.optLong("triggerAtMillis", 0L)
                if (triggerAt <= 0L) continue

                // Roll forward by 24h increments if timestamp is in the past
                while (triggerAt <= now + 1000L) {
                    triggerAt += 86_400_000L
                    obj.put("triggerAtMillis", triggerAt)
                    updated = true
                }

                scheduleSingleAlarm(
                    context = context,
                    alarmManager = alarmManager,
                    id = id,
                    triggerAtMillis = triggerAt,
                    prayerKey = obj.optString("prayerKey", ""),
                    prayerName = obj.optString("prayerName", "الصلاة"),
                    city = obj.optString("city", ""),
                    isPreAlert = obj.optBoolean("isPreAlert", false),
                    preMinutes = obj.optInt("preMinutes", 15)
                )
            }

            if (updated) {
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .edit()
                    .putString(KEY_ALARMS_JSON, arr.toString())
                    .apply()
            }
        }

        private fun scheduleSingleAlarm(
            context: Context,
            alarmManager: AlarmManager,
            id: Int,
            triggerAtMillis: Long,
            prayerKey: String,
            prayerName: String,
            city: String,
            isPreAlert: Boolean,
            preMinutes: Int
        ) {
            val intent = Intent(context, PrayerAlarmReceiver::class.java).apply {
                action = ACTION_PRAYER_ALARM
                putExtra("alarm_id", id)
                putExtra(PrayerAudioService.EXTRA_PRAYER_KEY, prayerKey)
                putExtra(PrayerAudioService.EXTRA_PRAYER_NAME, prayerName)
                putExtra(PrayerAudioService.EXTRA_CITY, city)
                putExtra(PrayerAudioService.EXTRA_IS_PRE_ALERT, isPreAlert)
                putExtra(PrayerAudioService.EXTRA_PRE_MINUTES, preMinutes)
            }
            val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            val pendingIntent = PendingIntent.getBroadcast(context, id, intent, piFlags)

            val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                alarmManager.canScheduleExactAlarms()
            } else {
                true
            }

            try {
                if (!isPreAlert && Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP && canExact) {
                    val showIntent = Intent(context, MainActivity::class.java)
                    val showPending = PendingIntent.getActivity(context, id, showIntent, piFlags)
                    alarmManager.setAlarmClock(
                        AlarmManager.AlarmClockInfo(triggerAtMillis, showPending),
                        pendingIntent
                    )
                } else if (canExact && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                } else if (canExact) {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                }
            } catch (_: SecurityException) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                }
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return

        if (action == ACTION_STOP_PRAYER_AUDIO) {
            PrayerAudioService.stopPlayback(context)
            return
        }

        if (action != ACTION_PRAYER_ALARM) return

        // Acquire brief PARTIAL_WAKE_LOCK (without invalid ACQUIRE_CAUSES_WAKEUP) and always release in finally
        var wakeLock: PowerManager.WakeLock? = null
        try {
            val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            wakeLock = pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "wird:prayer_receiver_wake")
            wakeLock?.acquire(15_000L)

            val alarmId = intent.getIntExtra("alarm_id", -1)
            val prayerKey = intent.getStringExtra(PrayerAudioService.EXTRA_PRAYER_KEY) ?: ""
            val prayerName = intent.getStringExtra(PrayerAudioService.EXTRA_PRAYER_NAME) ?: "الصلاة"
            val city = intent.getStringExtra(PrayerAudioService.EXTRA_CITY) ?: ""
            val isPreAlert = intent.getBooleanExtra(PrayerAudioService.EXTRA_IS_PRE_ALERT, false)
            val preMinutes = intent.getIntExtra(PrayerAudioService.EXTRA_PRE_MINUTES, 15)

            // Roll this alarm forward +24h automatically so it continues working even if user doesn't open app
            if (alarmId > 0) {
                rollForwardSingleAlarm(context, alarmId)
            }

            // Read latest sound preferences so any user customization is respected immediately
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val isFajr = prayerKey.equals("fajr", ignoreCase = true)
            val fajrPath = prefs.getString("prayer_fajr_azan_sound_path", "")
            val regularAzanPath = prefs.getString("prayer_azan_sound_path", "")
            val soundPath = if (isPreAlert && isFajr) {
                prefs.getString("prayer_fajr_pre_sound_path", "")
            } else if (isPreAlert) {
                prefs.getString("prayer_pre_sound_path", "")
            } else if (isFajr) {
                fajrPath
            } else {
                regularAzanPath
            }
            val fallbackRaw = if (isPreAlert && isFajr) {
                prefs.getString("prayer_fajr_pre_fallback_raw", "fagr") ?: "fagr"
            } else if (isPreAlert) {
                prefs.getString("prayer_pre_fallback_raw", "quran_bismillah") ?: "quran_bismillah"
            } else if (isFajr) {
                prefs.getString("prayer_fajr_azan_fallback_raw", "azan") ?: "azan"
            } else {
                prefs.getString("prayer_azan_fallback_raw", "azan") ?: "azan"
            }
            val soundMode = if (isPreAlert && isFajr) {
                prefs.getString("prayer_fajr_pre_sound_mode", "audio") ?: "audio"
            } else if (isPreAlert) {
                prefs.getString("prayer_pre_sound_mode", "audio") ?: "audio"
            } else if (isFajr) {
                prefs.getString("prayer_fajr_azan_sound_mode", "audio") ?: "audio"
            } else {
                prefs.getString("prayer_azan_sound_mode", "audio") ?: "audio"
            }

            val serviceIntent = Intent(context, PrayerAudioService::class.java).apply {
                this.action = PrayerAudioService.ACTION_PLAY_PRAYER_AUDIO
                putExtra(PrayerAudioService.EXTRA_PRAYER_KEY, prayerKey)
                putExtra(PrayerAudioService.EXTRA_PRAYER_NAME, prayerName)
                putExtra(PrayerAudioService.EXTRA_CITY, city)
                putExtra(PrayerAudioService.EXTRA_IS_PRE_ALERT, isPreAlert)
                putExtra(PrayerAudioService.EXTRA_PRE_MINUTES, preMinutes)
                putExtra(PrayerAudioService.EXTRA_SOUND_PATH, soundPath)
                putExtra(PrayerAudioService.EXTRA_FALLBACK_RAW, fallbackRaw)
                putExtra(PrayerAudioService.EXTRA_SOUND_MODE, soundMode)
            }

            try {
                ContextCompat.startForegroundService(context, serviceIntent)
            } catch (_: Exception) {
                postFallbackPrayerNotification(context, prayerName, city, isPreAlert, preMinutes)
            }
        } finally {
            runCatching {
                if (wakeLock?.isHeld == true) {
                    wakeLock.release()
                }
            }
        }
    }

    private fun postFallbackPrayerNotification(
        context: Context,
        prayerName: String,
        city: String,
        isPreAlert: Boolean,
        preMinutes: Int
    ) {
        runCatching {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    PrayerAudioService.CHANNEL_ID,
                    "أذان وتنبيهات الصلاة",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "إشعار مرئي لأذان الصلاة وتنبيه الاستعداد يحترم وضع الهاتف ومستوى صوته"
                    enableVibration(true)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                nm.createNotificationChannel(channel)
            }

            val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openPending = PendingIntent.getActivity(context, PrayerAudioService.SILENCED_NOTIFICATION_ID, openIntent, piFlags)

            val title = if (isPreAlert) "⏳ اقتربت صلاة $prayerName" else "🕌 حان الآن أذان صلاة $prayerName"
            val body = when {
                isPreAlert -> "بقي $preMinutes دقيقة على أذان $prayerName.. تأهب بالوضوء والاستعداد 🤲"
                city.isNotEmpty() -> "حي على الصلاة.. حي على الفلاح • أذان $prayerName حسب توقيت $city"
                else -> "حي على الصلاة.. حي على الفلاح • أذان $prayerName"
            }

            val notification = NotificationCompat.Builder(context, PrayerAudioService.CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setColor(Color.parseColor("#083B29"))
                .setAutoCancel(true)
                .setContentIntent(openPending)
                .build()

            nm.notify(PrayerAudioService.SILENCED_NOTIFICATION_ID, notification)
        }
    }

    private fun rollForwardSingleAlarm(context: Context, alarmId: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_ALARMS_JSON, null) ?: return
        try {
            val arr = JSONArray(raw)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val now = System.currentTimeMillis()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                if (obj.optInt("id", -1) == alarmId) {
                    var nextTrigger = obj.optLong("triggerAtMillis", now) + 86_400_000L
                    while (nextTrigger <= now + 60_000L) {
                        nextTrigger += 86_400_000L
                    }
                    obj.put("triggerAtMillis", nextTrigger)
                    prefs.edit().putString(KEY_ALARMS_JSON, arr.toString()).apply()

                    scheduleSingleAlarm(
                        context = context,
                        alarmManager = alarmManager,
                        id = alarmId,
                        triggerAtMillis = nextTrigger,
                        prayerKey = obj.optString("prayerKey", ""),
                        prayerName = obj.optString("prayerName", "الصلاة"),
                        city = obj.optString("city", ""),
                        isPreAlert = obj.optBoolean("isPreAlert", false),
                        preMinutes = obj.optInt("preMinutes", 15)
                    )
                    break
                }
            }
        } catch (_: Exception) {}
    }
}
