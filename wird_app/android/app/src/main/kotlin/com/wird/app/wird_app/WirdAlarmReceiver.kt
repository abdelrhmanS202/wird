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
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import androidx.core.app.NotificationCompat
import java.io.File

class WirdAlarmReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_TEST_ALARM = "com.wird.app.ACTION_TEST_ALARM"
        const val ACTION_DISMISS_ALARM = "com.wird.app.ACTION_DISMISS_ALARM"
        const val ACTION_MARK_ADHKAR_DONE = "com.wird.app.ACTION_MARK_ADHKAR_DONE"
        const val ACTION_TEST_ADHKAR_REMINDER = "com.wird.app.ACTION_TEST_ADHKAR_REMINDER"
        const val ALARM_CHANNEL_ID = "wird_alarm_notification_channel_v6"
        const val NOTIFICATION_ID = 99999

        private var activeMediaPlayer: MediaPlayer? = null
        private var activeRingtone: Ringtone? = null
        private val autoStopHandler = Handler(Looper.getMainLooper())
        private val flipMonitor = FlipToSilenceDetector.FlipMonitor()
        private val volumeMonitor = FlipToSilenceDetector.VolumeButtonMonitor()
        @Volatile
        var isPlaying: Boolean = false
            private set
        private var didBoostAlarmVolume = false
        private var originalAlarmVolume = -1
        private var cachedAudioManager: AudioManager? = null

        fun scheduleAlarm(
            context: Context,
            seconds: Long,
            rawName: String? = null,
            wirdTitle: String? = null,
            wirdType: String? = null,
            customSoundPath: String? = null
        ) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(context, WirdAlarmReceiver::class.java).apply {
                action = ACTION_TEST_ALARM
                if (!rawName.isNullOrEmpty()) {
                    putExtra("raw_name", rawName)
                }
                if (!wirdTitle.isNullOrEmpty()) {
                    putExtra("wird_title", wirdTitle)
                }
                if (!wirdType.isNullOrEmpty()) {
                    putExtra("wird_type", wirdType)
                }
                if (!customSoundPath.isNullOrEmpty()) {
                    putExtra("custom_sound_path", customSoundPath)
                }
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                NOTIFICATION_ID,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            )

            val triggerAt = System.currentTimeMillis() + (seconds * 1000L)

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
            }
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
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(context, WirdAlarmReceiver::class.java).apply {
                action = ACTION_TEST_ALARM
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
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
            }
        }

        fun cancelExactWirdAlarm(context: Context, alarmId: Int) {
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

        fun stopAlarm() {
            try {
                autoStopHandler.removeCallbacksAndMessages(null)
                flipMonitor.stop()
                volumeMonitor.stop()
                isPlaying = false
                activeMediaPlayer?.stop()
                activeMediaPlayer?.release()
                activeMediaPlayer = null
                activeRingtone?.stop()
                activeRingtone = null
                if (didBoostAlarmVolume && originalAlarmVolume >= 0) {
                    cachedAudioManager?.setStreamVolume(AudioManager.STREAM_ALARM, originalAlarmVolume, 0)
                }
                didBoostAlarmVolume = false
                originalAlarmVolume = -1
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }

        fun markAdhkarCompleted(context: Context, category: String) {
            try {
                val todayStr = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
                val isSabah = (category == "sabah")

                // 1. Prevent any further notifications today in native prefs
                val nativePrefs = context.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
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
                val queueArr = try { org.json.JSONArray(queueRaw) } catch (_: Exception) { org.json.JSONArray() }

                var mergedObj: org.json.JSONObject? = null
                val newArr = org.json.JSONArray()
                for (i in 0 until queueArr.length()) {
                    val item = queueArr.optJSONObject(i) ?: continue
                    if (item.optString("audit_date") == todayStr) {
                        mergedObj = item
                    } else {
                        newArr.put(item)
                    }
                }
                val targetObj = mergedObj ?: org.json.JSONObject().apply {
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
            stopAlarm()
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            nm?.cancel(NOTIFICATION_ID)
            return
        }

        // 1. Wake up screen with WakeLock
        try {
            val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            @Suppress("DEPRECATION")
            val wakeLock = pm?.newWakeLock(
                PowerManager.SCREEN_BRIGHT_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP or PowerManager.ON_AFTER_RELEASE,
                "wird:alarm_wakeup"
            )
            wakeLock?.acquire(25000)
        } catch (e: Exception) {
            e.printStackTrace()
        }

        val prefs = context.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
        val rawName = intent.getStringExtra("raw_name")
            ?: prefs.getString("selected_raw_sound", "wird_tone_1")
            ?: "wird_tone_1"
        val customSoundPath = intent.getStringExtra("custom_sound_path")
            ?: prefs.getString("wird_custom_sound_path", null)
        val wirdTitle = intent.getStringExtra("wird_title") ?: "الورد اليومي"
        val wirdType = intent.getStringExtra("wird_type") ?: "general"
        val ringOnSilent = intent.getBooleanExtra("ring_on_silent", prefs.getBoolean("adhan_ring_on_silent", true))
        val boostVolume = intent.getBooleanExtra("boost_volume", false)
        val flipToSilence = prefs.getBoolean("adhan_flip_to_silence", true)

        val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        val isDeviceSilent = am != null && am.ringerMode != AudioManager.RINGER_MODE_NORMAL

        if (!ringOnSilent && isDeviceSilent) {
            showAlarmNotification(context, wirdTitle, wirdType)
            return
        }

        if (flipToSilence) {
            FlipToSilenceDetector.checkIfInitiallyFaceDown(context) { isFaceDown ->
                if (isFaceDown) {
                    showAlarmNotification(context, wirdTitle, wirdType)
                } else {
                    playAlarm(context, rawName, customSoundPath, ringOnSilent, boostVolume, flipToSilence = true)
                    triggerVibration(context)
                    showAlarmNotification(context, wirdTitle, wirdType)
                }
            }
        } else {
            playAlarm(context, rawName, customSoundPath, ringOnSilent, boostVolume, flipToSilence = false)
            triggerVibration(context)
            showAlarmNotification(context, wirdTitle, wirdType)
        }
    }

    private fun playAlarm(
        context: Context,
        rawName: String,
        customSoundPath: String?,
        ringOnSilent: Boolean,
        boostVolume: Boolean,
        flipToSilence: Boolean
    ) {
        try {
            stopAlarm()

            val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            cachedAudioManager = am
            if ((ringOnSilent || boostVolume) && am != null) {
                val cur = am.getStreamVolume(AudioManager.STREAM_ALARM)
                val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_ALARM)
                if (boostVolume || cur <= 0) {
                    originalAlarmVolume = cur
                    val ratio = if (boostVolume) 0.85f else 0.7f
                    val target = (maxVol * ratio).toInt().coerceAtLeast(1)
                    if (target > cur || cur <= 0) {
                        am.setStreamVolume(AudioManager.STREAM_ALARM, target, 0)
                        didBoostAlarmVolume = true
                    }
                }
            }

            val alarmAttrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                .build()

            // 0. Play user-uploaded custom Wird audio file if present
            if (!customSoundPath.isNullOrEmpty()) {
                val customFile = File(customSoundPath)
                if (customFile.exists() && customFile.length() > 1024) {
                    try {
                        val mp = MediaPlayer().apply {
                            setAudioAttributes(alarmAttrs)
                            setDataSource(customFile.absolutePath)
                            setOnCompletionListener { stopAlarm() }
                            prepare()
                            start()
                        }
                        activeMediaPlayer = mp
                        isPlaying = true
                        if (flipToSilence) {
                            flipMonitor.start(context) { stopAlarm() }
                        }
                        volumeMonitor.start(context) { stopAlarm() }
                        autoStopHandler.postDelayed({ stopAlarm() }, 25000)
                        return
                    } catch (_: Exception) {}
                }
            }

            // 1. Play Custom Quran clip or gentle tone using MediaPlayer() with USAGE_ALARM set BEFORE prepare()
            if (rawName != "system") {
                val resId = context.resources.getIdentifier(rawName, "raw", context.packageName)
                if (resId != 0) {
                    val afd = context.resources.openRawResourceFd(resId)
                    if (afd != null) {
                        val mp = MediaPlayer().apply {
                            setAudioAttributes(alarmAttrs)
                            setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                            afd.close()
                            setOnCompletionListener {
                                stopAlarm()
                            }
                            prepare()
                            start()
                        }
                        activeMediaPlayer = mp
                        isPlaying = true

                        if (flipToSilence) {
                            flipMonitor.start(context) {
                                stopAlarm()
                            }
                        }

                        volumeMonitor.start(context) {
                            stopAlarm()
                        }

                        // Auto-stop safety after 25 seconds max
                        autoStopHandler.postDelayed({ stopAlarm() }, 25000)
                        return
                    }
                }
            }

            // 2. Play System Ringtone (Auto-stops after 6 seconds)
            var alertUri: Uri? = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            if (alertUri == null) {
                alertUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            }
            if (alertUri == null) {
                alertUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            }

            val ringtone = RingtoneManager.getRingtone(context, alertUri)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                ringtone.audioAttributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            } else {
                @Suppress("DEPRECATION")
                ringtone.streamType = AudioManager.STREAM_ALARM
            }
            ringtone?.play()
            activeRingtone = ringtone
            isPlaying = true

            if (flipToSilence) {
                flipMonitor.start(context) {
                    stopAlarm()
                }
            }

            volumeMonitor.start(context) {
                stopAlarm()
            }

            autoStopHandler.postDelayed({
                stopAlarm()
            }, 6000)
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun triggerVibration(context: Context) {
        try {
            val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator ?: return
            val pattern = longArrayOf(0, 500, 250, 500, 250, 600)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(pattern, -1)
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun showAlarmNotification(
        context: Context,
        wirdTitle: String = "الورد اليومي",
        wirdType: String = "general"
    ) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

        // Create Channel with NO sound (sound is managed purely by MediaPlayer to prevent overlapping)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                ALARM_CHANNEL_ID,
                "إشعار منبه الورد اليومي",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "إشعار مرئي لمنبه الورد اليومي بدون تكرار الصوت"
                enableVibration(false) // Handled by Vibrator
                setSound(null, null)   // CRITICAL: prevents Android from playing a second ringtone!
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setBypassDnd(true)
            }
            nm.createNotificationChannel(channel)
        }

        // Open App Intent
        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPendingIntent = PendingIntent.getActivity(
            context,
            NOTIFICATION_ID,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        )

        // Dismiss Intent
        val dismissIntent = Intent(context, WirdAlarmReceiver::class.java).apply {
            action = ACTION_DISMISS_ALARM
        }
        val dismissPendingIntent = PendingIntent.getBroadcast(
            context,
            NOTIFICATION_ID + 1,
            dismissIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        )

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

        val bigText = """
$notifTitle
═══════════════════════════
$notifBody
        """.trimIndent()

        val builder = NotificationCompat.Builder(context, ALARM_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setLargeIcon(logoBitmap)
            .setContentTitle(notifTitle)
            .setContentText(notifBody)
            .setStyle(
                NotificationCompat.BigTextStyle()
                    .setBigContentTitle(notifTitle)
                    .bigText(bigText)
                    .setSummaryText("وِرد • $safeTitle")
            )
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setColor(Color.parseColor("#083B29"))
            .setAutoCancel(true)
            .setContentIntent(openPendingIntent)
            .setFullScreenIntent(openPendingIntent, true)
            .addAction(
                android.R.drawable.ic_menu_agenda,
                actionLabel,
                openPendingIntent
            )
            .addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                "✕ إيقاف المنبه",
                dismissPendingIntent
            )

        nm.notify(NOTIFICATION_ID, builder.build())
    }
}
