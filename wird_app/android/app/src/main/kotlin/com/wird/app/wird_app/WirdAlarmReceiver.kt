package com.wird.app.wird_app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.Color
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject

class WirdAlarmReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_TEST_ALARM = "com.wird.app.ACTION_TEST_ALARM"
        const val ACTION_DISMISS_ALARM = "com.wird.app.ACTION_DISMISS_ALARM"
        const val ACTION_MARK_ADHKAR_DONE = "com.wird.app.ACTION_MARK_ADHKAR_DONE"
        const val ACTION_TEST_ADHKAR_REMINDER = "com.wird.app.ACTION_TEST_ADHKAR_REMINDER"
        const val ALARM_CHANNEL_ID = WirdAudioService.ALARM_CHANNEL_ID
        private const val LEGACY_ALARM_CHANNEL_ID = "wird_alarm_notification_channel_v6"
        const val NOTIFICATION_ID = WirdAudioService.NOTIFICATION_ID

        private const val PREFS_NAME = "wird_native_prefs"
        private const val KEY_WIRD_ALARMS_JSON = "scheduled_wird_alarms_json"

        val isPlaying: Boolean
            get() = WirdAudioService.isPlaying

        private fun scheduleExactCompat(
            alarmManager: AlarmManager,
            triggerAtMillis: Long,
            pendingIntent: PendingIntent
        ) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    if (alarmManager.canScheduleExactAlarms()) {
                        alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                    } else {
                        alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                    }
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                }
            } catch (_: SecurityException) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                }
            }
        }

        fun scheduleAlarm(
            context: Context,
            seconds: Long,
            rawName: String? = null,
            wirdTitle: String? = null,
            wirdType: String? = null,
            customSoundPath: String? = null
        ) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val safeCustomPath = if (MainActivity.isSafeAppAudioPath(context, customSoundPath)) customSoundPath else null
            val intent = Intent(context, WirdAlarmReceiver::class.java).apply {
                action = ACTION_TEST_ALARM
                if (!rawName.isNullOrEmpty()) putExtra("raw_name", rawName)
                if (!wirdTitle.isNullOrEmpty()) putExtra("wird_title", wirdTitle)
                if (!wirdType.isNullOrEmpty()) putExtra("wird_type", wirdType)
                if (!safeCustomPath.isNullOrEmpty()) putExtra("custom_sound_path", safeCustomPath)
                putExtra("ring_on_silent", true)
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                NOTIFICATION_ID,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            )
            val triggerAt = System.currentTimeMillis() + (seconds * 1000L)
            scheduleExactCompat(alarmManager, triggerAt, pendingIntent)
        }

        fun scheduleExactWirdAlarm(
            context: Context,
            alarmId: Int,
            triggerAtMillis: Long,
            rawName: String? = null,
            wirdTitle: String? = null,
            wirdType: String? = null,
            customSoundPath: String? = null,
            ringOnSilent: Boolean = true,
            boostVolume: Boolean = false
        ) {
            val safeCustomPath = if (MainActivity.isSafeAppAudioPath(context, customSoundPath)) customSoundPath else null
            persistWirdAlarm(
                context = context,
                alarmId = alarmId,
                triggerAtMillis = triggerAtMillis,
                rawName = rawName,
                wirdTitle = wirdTitle,
                wirdType = wirdType,
                customSoundPath = safeCustomPath,
                ringOnSilent = ringOnSilent,
                boostVolume = boostVolume
            )
            scheduleSingleExactAlarm(
                context = context,
                alarmId = alarmId,
                triggerAtMillis = triggerAtMillis,
                rawName = rawName,
                wirdTitle = wirdTitle,
                wirdType = wirdType,
                customSoundPath = safeCustomPath,
                ringOnSilent = ringOnSilent,
                boostVolume = boostVolume
            )
        }

        private fun scheduleSingleExactAlarm(
            context: Context,
            alarmId: Int,
            triggerAtMillis: Long,
            rawName: String?,
            wirdTitle: String?,
            wirdType: String?,
            customSoundPath: String?,
            ringOnSilent: Boolean,
            boostVolume: Boolean
        ) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(context, WirdAlarmReceiver::class.java).apply {
                action = ACTION_TEST_ALARM
                putExtra("alarm_id", alarmId)
                if (!rawName.isNullOrEmpty()) putExtra("raw_name", rawName)
                if (!wirdTitle.isNullOrEmpty()) putExtra("wird_title", wirdTitle)
                if (!wirdType.isNullOrEmpty()) putExtra("wird_type", wirdType)
                if (!customSoundPath.isNullOrEmpty()) putExtra("custom_sound_path", customSoundPath)
                putExtra("ring_on_silent", ringOnSilent)
                putExtra("boost_volume", boostVolume)
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                alarmId,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            )
            scheduleExactCompat(alarmManager, triggerAtMillis, pendingIntent)
        }

        private fun persistWirdAlarm(
            context: Context,
            alarmId: Int,
            triggerAtMillis: Long,
            rawName: String?,
            wirdTitle: String?,
            wirdType: String?,
            customSoundPath: String?,
            ringOnSilent: Boolean,
            boostVolume: Boolean
        ) {
            runCatching {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val existing = try {
                    JSONArray(prefs.getString(KEY_WIRD_ALARMS_JSON, "[]") ?: "[]")
                } catch (_: Exception) {
                    JSONArray()
                }
                val updated = JSONArray()
                for (i in 0 until existing.length()) {
                    val obj = existing.optJSONObject(i) ?: continue
                    if (obj.optInt("alarmId", -1) != alarmId) {
                        updated.put(obj)
                    }
                }
                updated.put(JSONObject().apply {
                    put("alarmId", alarmId)
                    put("triggerAtMillis", triggerAtMillis)
                    put("rawName", rawName ?: "")
                    put("wirdTitle", wirdTitle ?: "")
                    put("wirdType", wirdType ?: "")
                    put("customSoundPath", customSoundPath ?: "")
                    put("ringOnSilent", ringOnSilent)
                    put("boostVolume", boostVolume)
                })
                prefs.edit().putString(KEY_WIRD_ALARMS_JSON, updated.toString()).apply()
            }
        }

        private fun removePersistedWirdAlarm(context: Context, alarmId: Int) {
            runCatching {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val existing = try {
                    JSONArray(prefs.getString(KEY_WIRD_ALARMS_JSON, "[]") ?: "[]")
                } catch (_: Exception) {
                    return
                }
                val updated = JSONArray()
                for (i in 0 until existing.length()) {
                    val obj = existing.optJSONObject(i) ?: continue
                    if (obj.optInt("alarmId", -1) != alarmId) {
                        updated.put(obj)
                    }
                }
                prefs.edit().putString(KEY_WIRD_ALARMS_JSON, updated.toString()).apply()
            }
        }

        fun reschedulePersistedAlarms(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_WIRD_ALARMS_JSON, null) ?: return
            val arr = try { JSONArray(raw) } catch (_: Exception) { return }
            val now = System.currentTimeMillis()
            val activeArr = JSONArray()

            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val alarmId = obj.optInt("alarmId", -1)
                var triggerAt = obj.optLong("triggerAtMillis", 0L)
                if (alarmId < 0 || triggerAt <= 0L) continue

                // Roll forward daily Wird alarms by 24h if missed during downtime
                while (triggerAt <= now + 1000L) {
                    triggerAt += 86_400_000L
                }
                obj.put("triggerAtMillis", triggerAt)
                activeArr.put(obj)

                scheduleSingleExactAlarm(
                    context = context,
                    alarmId = alarmId,
                    triggerAtMillis = triggerAt,
                    rawName = obj.optString("rawName", "").ifEmpty { null },
                    wirdTitle = obj.optString("wirdTitle", "").ifEmpty { null },
                    wirdType = obj.optString("wirdType", "").ifEmpty { null },
                    customSoundPath = obj.optString("customSoundPath", "").ifEmpty { null },
                    ringOnSilent = obj.optBoolean("ringOnSilent", true),
                    boostVolume = obj.optBoolean("boostVolume", false)
                )
            }
            prefs.edit().putString(KEY_WIRD_ALARMS_JSON, activeArr.toString()).apply()
        }

        fun cancelExactWirdAlarm(context: Context, alarmId: Int) {
            removePersistedWirdAlarm(context, alarmId)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(context, WirdAlarmReceiver::class.java).apply {
                action = ACTION_TEST_ALARM
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                alarmId,
                intent,
                PendingIntent.FLAG_NO_CREATE or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            )
            if (pendingIntent != null) {
                alarmManager.cancel(pendingIntent)
                pendingIntent.cancel()
            }
        }

        fun stopAlarm(context: Context? = null) {
            WirdAudioService.stopPlayback(context)
        }

        fun markAdhkarCompleted(context: Context, category: String) {
            try {
                val todayStr = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
                val isSabah = (category == "sabah")

                // 1. Prevent any further notifications today in native prefs
                val nativePrefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                nativePrefs.edit().apply {
                    if (isSabah) {
                        putString("morning_adhkar_sent_date", todayStr)
                    } else {
                        putString("evening_adhkar_sent_date", todayStr)
                    }
                    apply()
                }

                // 2. Record completion & enqueue audit sync in FlutterSharedPreferences
                val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                val doneKey = if (isSabah) "flutter.morning_adhkar_done_$todayStr" else "flutter.evening_adhkar_done_$todayStr"
                val auditDhikrKey = "flutter.spiritual_audit_${todayStr}_dhikr"

                val queueRaw = flutterPrefs.getString("flutter.SYNC_QUEUE_AUDITS", "[]") ?: "[]"
                val queueArr = try { JSONArray(queueRaw) } catch (_: Exception) { JSONArray() }

                var mergedObj: JSONObject? = null
                val newArr = JSONArray()
                for (i in 0 until queueArr.length()) {
                    val item = queueArr.optJSONObject(i) ?: continue
                    if (item.optString("audit_date") == todayStr) {
                        mergedObj = item
                    } else {
                        newArr.put(item)
                    }
                }
                val targetObj = mergedObj ?: JSONObject().apply {
                    put("audit_date", todayStr)
                }
                targetObj.put("dhikr_completed", true)
                if (isSabah) {
                    targetObj.put("sabah_adhkar_completed", true)
                } else {
                    targetObj.put("masaa_adhkar_completed", true)
                }
                newArr.put(targetObj)

                flutterPrefs.edit()
                    .putBoolean(doneKey, true)
                    .putBoolean(auditDhikrKey, true)
                    .putString("flutter.SYNC_QUEUE_AUDITS", newArr.toString())
                    .apply()

                // 3. Cancel active alert notification & overlay
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                nm?.cancel(SocialMediaGuardService.ALERT_NOTIFICATION_ID)
                SocialMediaGuardService.dismissOverlay(context)
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_TEST_ADHKAR_REMINDER) {
            val category = intent.getStringExtra("category") ?: "masaa"
            SocialMediaGuardService.triggerTestAdhkarReminder(context, isSabah = (category == "sabah"))
            return
        }

        if (intent.action == ACTION_MARK_ADHKAR_DONE) {
            val category = intent.getStringExtra("category") ?: "masaa"
            markAdhkarCompleted(context, category)
            return
        }

        if (intent.action == ACTION_DISMISS_ALARM) {
            stopAlarm(context)
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            nm?.cancel(NOTIFICATION_ID)
            nm?.cancel(WirdAudioService.SILENT_NOTIFICATION_ID)
            return
        }

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val rawName = intent.getStringExtra("raw_name")
            ?: prefs.getString("selected_raw_sound", "wird_tone_1")
            ?: "wird_tone_1"
        val customSoundPath = intent.getStringExtra("custom_sound_path")
            ?: prefs.getString("wird_custom_sound_path", null)
        val wirdTitle = intent.getStringExtra("wird_title") ?: "الورد اليومي"
        val wirdType = intent.getStringExtra("wird_type") ?: "general"
        val ringOnSilent = intent.getBooleanExtra("ring_on_silent", false)

        val pm = context.getSystemService(Context.POWER_SERVICE) as? android.os.PowerManager
        val wakeLock = pm?.newWakeLock(android.os.PowerManager.PARTIAL_WAKE_LOCK, "WirdApp::WirdAlarmWakeLock")
        try {
            wakeLock?.acquire(10_000L)

            val serviceIntent = Intent(context, WirdAudioService::class.java).apply {
                action = WirdAudioService.ACTION_PLAY_WIRD_ALARM
                putExtra(WirdAudioService.EXTRA_RAW_NAME, rawName)
                putExtra(WirdAudioService.EXTRA_CUSTOM_SOUND_PATH, customSoundPath ?: "")
                putExtra(WirdAudioService.EXTRA_WIRD_TITLE, wirdTitle)
                putExtra(WirdAudioService.EXTRA_WIRD_TYPE, wirdType)
                putExtra(WirdAudioService.EXTRA_RING_ON_SILENT, ringOnSilent)
            }

            try {
                ContextCompat.startForegroundService(context, serviceIntent)
            } catch (_: Exception) {
                // Fallback to a direct high-priority notification if FGS launch is restricted
                showFallbackAlarmNotification(context, wirdTitle, wirdType)
            }
        } finally {
            if (wakeLock?.isHeld == true) {
                runCatching { wakeLock.release() }
            }
        }
    }

    private fun showFallbackAlarmNotification(
        context: Context,
        wirdTitle: String = "الورد اليومي",
        wirdType: String = "general"
    ) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            runCatching { nm.deleteNotificationChannel(LEGACY_ALARM_CHANNEL_ID) }
            val channel = NotificationChannel(
                ALARM_CHANNEL_ID,
                "إشعار منبه الورد اليومي",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "إشعار مرئي لمنبه الورد اليومي يحترم مستوى صوت الهاتف والوضع الصامت"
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
        val openPendingIntent = PendingIntent.getActivity(context, NOTIFICATION_ID, openIntent, piFlags)

        val dismissIntent = Intent(context, WirdAlarmReceiver::class.java).apply {
            action = ACTION_DISMISS_ALARM
        }
        val dismissPendingIntent = PendingIntent.getBroadcast(context, NOTIFICATION_ID + 1, dismissIntent, piFlags)

        val logoBitmap = BitmapFactory.decodeResource(context.resources, R.mipmap.ic_launcher)
        val safeTitle = wirdTitle.trim().ifEmpty { "الورد اليومي" }
        val (notifTitle, notifBody, actionLabel) = when (wirdType.lowercase()) {
            "sleep" -> Triple(
                "🌙 حان موعد: $safeTitle",
                "حان وقت ورد النوم والسكينة، استعن بالله وابدأ الآن 🌙",
                "🌙 فتح ورد النوم"
            )
            "study", "work" -> Triple(
                "📚 حان موعد: $safeTitle",
                "استعن بالله وابدأ $safeTitle بتركيز وهمة ✨",
                "📚 بدء الورد الآن"
            )
            "quran" -> Triple(
                "📖 حان موعد: $safeTitle",
                "استعن بالله وافتح مصحفك لتبدأ $safeTitle الآن 🌿",
                "📖 فتح المصحف الآن"
            )
            else -> Triple(
                "⏰ حان موعد: $safeTitle",
                "استعن بالله وابدأ $safeTitle الآن ✨",
                "📖 فتح الورد الآن"
            )
        }

        val notification = NotificationCompat.Builder(context, ALARM_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setLargeIcon(logoBitmap)
            .setContentTitle(notifTitle)
            .setContentText(notifBody)
            .setStyle(NotificationCompat.BigTextStyle().setBigContentTitle(notifTitle).bigText(notifBody))
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setColor(Color.parseColor("#083B29"))
            .setAutoCancel(true)
            .setContentIntent(openPendingIntent)
            .addAction(android.R.drawable.ic_menu_agenda, actionLabel, openPendingIntent)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "✕ إيقاف المنبه", dismissPendingIntent)
            .build()

        nm.notify(NOTIFICATION_ID, notification)
    }
}
