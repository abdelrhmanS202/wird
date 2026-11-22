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

class WirdAlarmReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_TEST_ALARM = "com.wird.app.ACTION_TEST_ALARM"
        const val ACTION_DISMISS_ALARM = "com.wird.app.ACTION_DISMISS_ALARM"
        const val ALARM_CHANNEL_ID = "wird_alarm_notification_channel_v6"
        const val NOTIFICATION_ID = 99999

        private var activeMediaPlayer: MediaPlayer? = null
        private var activeRingtone: Ringtone? = null
        private val autoStopHandler = Handler(Looper.getMainLooper())

        fun scheduleAlarm(context: Context, seconds: Long, rawName: String? = null) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(context, WirdAlarmReceiver::class.java).apply {
                action = ACTION_TEST_ALARM
                if (!rawName.isNullOrEmpty()) {
                    putExtra("raw_name", rawName)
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

        fun stopAlarm() {
            try {
                autoStopHandler.removeCallbacksAndMessages(null)
                activeMediaPlayer?.stop()
                activeMediaPlayer?.release()
                activeMediaPlayer = null
                activeRingtone?.stop()
                activeRingtone = null
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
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
            wakeLock?.acquire(20000)
        } catch (e: Exception) {
            e.printStackTrace()
        }

        // 2. Resolve selected ringtone cleanly (Single sound source, NO overlapping)
        val rawName = intent.getStringExtra("raw_name")
            ?: context.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                .getString("selected_raw_sound", "quran_bismillah")
            ?: "quran_bismillah"

        // 3. Play ONLY the selected sound
        playAlarm(context, rawName)

        // 4. Vibrate in alarm pulses
        triggerVibration(context)

        // 5. Show Big Alarm Notification (Silent channel, so it NEVER duplicates the audio)
        showAlarmNotification(context)
    }

    private fun playAlarm(context: Context, rawName: String) {
        try {
            stopAlarm()

            // 1. Play Custom Quran clip or gentle tone if not system
            if (rawName != "system") {
                val resId = context.resources.getIdentifier(rawName, "raw", context.packageName)
                if (resId != 0) {
                    val mp = MediaPlayer.create(context, resId)
                    if (mp != null) {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                            mp.setAudioAttributes(
                                AudioAttributes.Builder()
                                    .setUsage(AudioAttributes.USAGE_ALARM)
                                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                                    .build()
                            )
                        }
                        mp.setOnCompletionListener {
                            stopAlarm()
                        }
                        mp.start()
                        activeMediaPlayer = mp

                        // Auto-stop safety after 5 seconds max
                        autoStopHandler.postDelayed({ stopAlarm() }, 5000)
                        return
                    }
                }
            }

            // 2. Play System Ringtone (Auto-stops after 3.5 seconds)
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

            // Automatically stop after 3.5 seconds so it doesn't drag on!
            autoStopHandler.postDelayed({
                stopAlarm()
            }, 3500)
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

    private fun showAlarmNotification(context: Context) {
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

        val bigText = """
═══════════════════════════
﴿ وَرَتِّلِ الْقُرْآنَ تَرْتِيلًا ﴾
═══════════════════════════

حان الآن موعد وردك اليومي المبارك! ✨
رنين المنبه شغال بنجاح في الخلفية على هاتفك.
استعن بالله وافتح مصحفك لتبدأ تلاوة وردك الآن 🌿
        """.trimIndent()

        val builder = NotificationCompat.Builder(context, ALARM_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setLargeIcon(logoBitmap)
            .setContentTitle("🔔 حان الآن موعد الورد اليومي المبارك")
            .setContentText("ما شاء الله! رنين المنبه يعمل بنجاح في الخلفية على هاتفك ✨")
            .setStyle(
                NotificationCompat.BigTextStyle()
                    .setBigContentTitle("🔔 حان الآن موعد الورد اليومي المبارك")
                    .bigText(bigText)
                    .setSummaryText("وِرد • المنبه الذكي 🛡️")
            )
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setColor(Color.parseColor("#083B29"))
            .setAutoCancel(true)
            .setContentIntent(openPendingIntent)
            .setFullScreenIntent(openPendingIntent, true)
            .addAction(
                android.R.drawable.ic_menu_agenda,
                "📖 فتح المصحف الآن",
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
