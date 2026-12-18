package com.wird.app.wird_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.BitmapFactory
import android.graphics.Color
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import androidx.core.app.NotificationCompat
import java.io.File

/**
 * Foreground mediaPlayback service that plays the full Prayer Adhan or Pre-Prayer Takbira/sound
 * reliably in the background, bypasses device Silent/Vibrate mode via USAGE_ALARM,
 * and silences immediately if the phone is placed or flipped face-down.
 */
class PrayerAudioService : Service() {

    companion object {
        const val ACTION_PLAY_PRAYER_AUDIO = "com.wird.app.ACTION_PLAY_PRAYER_AUDIO"
        const val ACTION_STOP_PRAYER_AUDIO = "com.wird.app.ACTION_STOP_PRAYER_AUDIO"

        const val EXTRA_PRAYER_KEY = "prayer_key"
        const val EXTRA_PRAYER_NAME = "prayer_name"
        const val EXTRA_CITY = "city"
        const val EXTRA_IS_PRE_ALERT = "is_pre_alert"
        const val EXTRA_PRE_MINUTES = "pre_minutes"
        const val EXTRA_SOUND_PATH = "sound_path"
        const val EXTRA_FALLBACK_RAW = "fallback_raw"
        const val EXTRA_SOUND_MODE = "sound_mode"
        const val EXTRA_IS_TEST = "is_test"

        const val CHANNEL_ID = "wird_prayer_playback_silent_v1"
        const val NOTIFICATION_ID = 77001
        const val SILENCED_NOTIFICATION_ID = 77002

        @Volatile
        var isPlaying: Boolean = false
            private set

        fun stopPlayback(context: Context) {
            try {
                context.stopService(Intent(context, PrayerAudioService::class.java))
            } catch (_: Exception) {}
        }
    }

    private var mediaPlayer: MediaPlayer? = null
    private var ringtone: Ringtone? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var audioManager: AudioManager? = null
    private var audioFocusRequest: AudioFocusRequest? = null
    private var didBoostAlarmVolume = false
    private var originalAlarmVolume = -1
    private val mainHandler = Handler(Looper.getMainLooper())
    private val flipMonitor = FlipToSilenceDetector.FlipMonitor()
    private val volumeMonitor = FlipToSilenceDetector.VolumeButtonMonitor()
    private var currentSessionId = 0

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP_PRAYER_AUDIO) {
            cleanupPlayback()
            stopForegroundCompat()
            stopSelf()
            return START_NOT_STICKY
        }

        val prayerKey = intent?.getStringExtra(EXTRA_PRAYER_KEY) ?: ""
        val prayerName = intent?.getStringExtra(EXTRA_PRAYER_NAME) ?: "الصلاة"
        val city = intent?.getStringExtra(EXTRA_CITY) ?: ""
        val isPreAlert = intent?.getBooleanExtra(EXTRA_IS_PRE_ALERT, false) ?: false
        val preMinutes = intent?.getIntExtra(EXTRA_PRE_MINUTES, 15) ?: 15
        val soundPath = intent?.getStringExtra(EXTRA_SOUND_PATH)
        val fallbackRaw = intent?.getStringExtra(EXTRA_FALLBACK_RAW)
            ?: if (isPreAlert) "quran_bismillah" else "azan"
        val soundMode = intent?.getStringExtra(EXTRA_SOUND_MODE) ?: "audio"
        val isTest = intent?.getBooleanExtra(EXTRA_IS_TEST, false) ?: false

        createSilentNotificationChannel()
        val notification = buildNotification(
            prayerName = prayerName,
            city = city,
            isPreAlert = isPreAlert,
            preMinutes = preMinutes,
            isTest = isTest
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        cleanupPlayback()
        currentSessionId++
        val sessionId = currentSessionId

        acquireWakeLock()

        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
        val ringOnSilent = prefs.getBoolean("adhan_ring_on_silent", true)
        val flipToSilence = prefs.getBoolean("adhan_flip_to_silence", true)

        val am = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        audioManager = am
        val isDeviceSilent = am != null && am.ringerMode != AudioManager.RINGER_MODE_NORMAL

        // If user explicitly turned off "ring on silent" and phone is in silent/vibrate mode, stay silent.
        if (!ringOnSilent && isDeviceSilent) {
            postSilentInfoNotification(
                prayerName = prayerName,
                isPreAlert = isPreAlert,
                preMinutes = preMinutes,
                reason = "الهاتف في الوضع الصامت"
            )
            cleanupPlayback()
            stopForegroundCompat()
            stopSelf()
            return START_NOT_STICKY
        }

        if (flipToSilence) {
            FlipToSilenceDetector.checkIfInitiallyFaceDown(this) { isFaceDown ->
                if (sessionId != currentSessionId) return@checkIfInitiallyFaceDown
                if (isFaceDown) {
                    postSilentInfoNotification(
                        prayerName = prayerName,
                        isPreAlert = isPreAlert,
                        preMinutes = preMinutes,
                        reason = "تم كتم الصوت لأن الهاتف مقلوب 🔕"
                    )
                    cleanupPlayback()
                    stopForegroundCompat()
                    stopSelf()
                } else {
                    startAudioAndMonitorFlip(
                        sessionId = sessionId,
                        prayerKey = prayerKey,
                        prayerName = prayerName,
                        isPreAlert = isPreAlert,
                        preMinutes = preMinutes,
                        soundPath = soundPath,
                        fallbackRaw = fallbackRaw,
                        soundMode = soundMode,
                        ringOnSilent = ringOnSilent,
                        flipToSilence = true
                    )
                }
            }
        } else {
            startAudioAndMonitorFlip(
                sessionId = sessionId,
                prayerKey = prayerKey,
                prayerName = prayerName,
                isPreAlert = isPreAlert,
                preMinutes = preMinutes,
                soundPath = soundPath,
                fallbackRaw = fallbackRaw,
                soundMode = soundMode,
                ringOnSilent = ringOnSilent,
                flipToSilence = false
            )
        }

        return START_NOT_STICKY
    }

    private fun startAudioAndMonitorFlip(
        sessionId: Int,
        prayerKey: String,
        prayerName: String,
        isPreAlert: Boolean,
        preMinutes: Int,
        soundPath: String?,
        fallbackRaw: String,
        soundMode: String,
        ringOnSilent: Boolean,
        flipToSilence: Boolean
    ) {
        if (sessionId != currentSessionId) return

        val alarmAttrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()

        requestAlarmAudioFocus(alarmAttrs)
        ensureAlarmStreamAudible(ringOnSilent)

        val started = playResolvedAudio(
            prayerKey = prayerKey,
            prayerName = prayerName,
            soundPath = soundPath,
            fallbackRaw = fallbackRaw,
            soundMode = soundMode,
            isPreAlert = isPreAlert,
            alarmAttrs = alarmAttrs
        )

        if (!started) {
            cleanupPlayback()
            stopForegroundCompat()
            stopSelf()
            return
        }

        isPlaying = true
        triggerGentleVibration(isPreAlert)

        if (flipToSilence) {
            flipMonitor.start(this) {
                if (sessionId != currentSessionId) return@start
                postSilentInfoNotification(
                    prayerName = prayerName,
                    isPreAlert = isPreAlert,
                    preMinutes = preMinutes,
                    reason = "تم كتم الصوت بقلب الهاتف 🔕"
                )
                cleanupPlayback()
                stopForegroundCompat()
                stopSelf()
            }
        }

        volumeMonitor.start(this) {
            if (sessionId != currentSessionId) return@start
            postSilentInfoNotification(
                prayerName = prayerName,
                isPreAlert = isPreAlert,
                preMinutes = preMinutes,
                reason = "تم كتم الصوت بزر الصوت 🔕"
            )
            cleanupPlayback()
            stopForegroundCompat()
            stopSelf()
        }
    }

    private fun playResolvedAudio(
        prayerKey: String,
        prayerName: String,
        soundPath: String?,
        fallbackRaw: String,
        soundMode: String,
        isPreAlert: Boolean,
        alarmAttrs: AudioAttributes
    ): Boolean {
        val maxDurationMs = if (isPreAlert) 45_000L else 300_000L

        // 0. Per-prayer pre-alert: dedicated Fajr sound (fagr.mp3) vs Arabic spoken prayer-name alert
        if (isPreAlert && soundPath.isNullOrEmpty() && fallbackRaw == "fagr" && soundMode == "audio") {
            if (tryPlayRawResource("fagr", alarmAttrs, maxDurationMs)) {
                return true
            }
            val sessionId = currentSessionId
            return FajrPreAlertPlayer.speak(this, prayerKey, prayerName, alarmAttrs) {
                if (sessionId == currentSessionId) finishPlaybackAndStop()
            }
        }
        if (isPreAlert && (soundMode == "prayer_name_voice" || fallbackRaw == "prayer_name_voice")) {
            val sessionId = currentSessionId
            return FajrPreAlertPlayer.speak(this, prayerKey, prayerName, alarmAttrs) {
                if (sessionId == currentSessionId) finishPlaybackAndStop()
            }
        }

        // 1. System default ringtone/alarm mode
        if (soundMode == "system") {
            return playSystemSound(alarmAttrs, if (isPreAlert) 6_000L else 15_000L)
        }

        // 2. Custom or cached local file path
        if (!soundPath.isNullOrEmpty()) {
            val file = File(soundPath)
            if (file.exists() && file.length() > 1024) {
                if (tryPlayFile(file.absolutePath, alarmAttrs, maxDurationMs)) {
                    return true
                }
            }
        }

        // 3. Bundled res/raw resource fallback (guaranteed offline)
        if (tryPlayRawResource(fallbackRaw, alarmAttrs, maxDurationMs)) {
            return true
        }

        // 4. Last-resort fallback to bundled azan.mp3 or system alarm
        if (fallbackRaw != "azan" && tryPlayRawResource("azan", alarmAttrs, maxDurationMs)) {
            return true
        }
        return playSystemSound(alarmAttrs, 10_000L)
    }

    private fun tryPlayFile(path: String, alarmAttrs: AudioAttributes, maxDurationMs: Long): Boolean {
        return try {
            val mp = MediaPlayer().apply {
                setAudioAttributes(alarmAttrs)
                setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                setDataSource(path)
                setOnCompletionListener {
                    finishPlaybackAndStop()
                }
                setOnErrorListener { _, _, _ ->
                    finishPlaybackAndStop()
                    true
                }
                prepare()
                start()
            }
            mediaPlayer = mp
            mainHandler.postDelayed({ finishPlaybackAndStop() }, maxDurationMs)
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    private fun tryPlayRawResource(rawName: String, alarmAttrs: AudioAttributes, maxDurationMs: Long): Boolean {
        return try {
            val resId = resources.getIdentifier(rawName, "raw", packageName)
            if (resId == 0) return false
            val afd = resources.openRawResourceFd(resId) ?: return false
            val mp = MediaPlayer().apply {
                setAudioAttributes(alarmAttrs)
                setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
                setOnCompletionListener {
                    finishPlaybackAndStop()
                }
                setOnErrorListener { _, _, _ ->
                    finishPlaybackAndStop()
                    true
                }
                prepare()
                start()
            }
            mediaPlayer = mp
            mainHandler.postDelayed({ finishPlaybackAndStop() }, maxDurationMs)
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    private fun playSystemSound(alarmAttrs: AudioAttributes, durationMs: Long): Boolean {
        return try {
            val alertUri: Uri? = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            val r = RingtoneManager.getRingtone(this, alertUri) ?: return false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                r.audioAttributes = alarmAttrs
            } else {
                @Suppress("DEPRECATION")
                r.streamType = AudioManager.STREAM_ALARM
            }
            r.play()
            ringtone = r
            mainHandler.postDelayed({ finishPlaybackAndStop() }, durationMs)
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    private fun finishPlaybackAndStop() {
        cleanupPlayback()
        stopForegroundCompat()
        stopSelf()
    }

    private fun ensureAlarmStreamAudible(ringOnSilent: Boolean) {
        if (!ringOnSilent) return
        val am = audioManager ?: return
        try {
            val currentVol = am.getStreamVolume(AudioManager.STREAM_ALARM)
            if (currentVol <= 0) {
                originalAlarmVolume = currentVol
                val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_ALARM)
                val targetVol = (maxVol * 0.7f).toInt().coerceAtLeast(1)
                am.setStreamVolume(AudioManager.STREAM_ALARM, targetVol, 0)
                didBoostAlarmVolume = true
            }
        } catch (_: Exception) {}
    }

    private fun restoreAlarmStreamVolume() {
        if (!didBoostAlarmVolume) return
        val am = audioManager
        if (am != null && originalAlarmVolume >= 0) {
            try {
                am.setStreamVolume(AudioManager.STREAM_ALARM, originalAlarmVolume, 0)
            } catch (_: Exception) {}
        }
        didBoostAlarmVolume = false
        originalAlarmVolume = -1
    }

    private fun requestAlarmAudioFocus(alarmAttrs: AudioAttributes) {
        val am = audioManager ?: return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(alarmAttrs)
                    .setAcceptsDelayedFocusGain(false)
                    .setOnAudioFocusChangeListener { }
                    .build()
                am.requestAudioFocus(req)
                audioFocusRequest = req
            } else {
                @Suppress("DEPRECATION")
                am.requestAudioFocus(null, AudioManager.STREAM_ALARM, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            }
        } catch (_: Exception) {}
    }

    private fun abandonAlarmAudioFocus() {
        val am = audioManager ?: return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                audioFocusRequest?.let { am.abandonAudioFocusRequest(it) }
                audioFocusRequest = null
            } else {
                @Suppress("DEPRECATION")
                am.abandonAudioFocus(null)
            }
        } catch (_: Exception) {}
    }

    private fun triggerGentleVibration(isPreAlert: Boolean) {
        try {
            val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator ?: return
            val pattern = if (isPreAlert) {
                longArrayOf(0, 350, 200, 350)
            } else {
                longArrayOf(0, 500, 250, 500, 250, 600)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(pattern, -1)
            }
        } catch (_: Exception) {}
    }

    private fun acquireWakeLock() {
        try {
            val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
            if (wakeLock?.isHeld == true) return
            wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "wird:prayer_audio_lock").apply {
                acquire(320_000L)
            }
        } catch (_: Exception) {}
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {}
        wakeLock = null
    }

    private fun cleanupPlayback() {
        isPlaying = false
        mainHandler.removeCallbacksAndMessages(null)
        flipMonitor.stop()
        volumeMonitor.stop()

        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {}
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {}
        mediaPlayer = null

        try {
            ringtone?.stop()
        } catch (_: Exception) {}
        ringtone = null

        FajrPreAlertPlayer.stop()

        try {
            val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            vibrator?.cancel()
        } catch (_: Exception) {}

        restoreAlarmStreamVolume()
        abandonAlarmAudioFocus()
        releaseWakeLock()
    }

    private fun stopForegroundCompat() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
        } catch (_: Exception) {}
    }

    override fun onDestroy() {
        cleanupPlayback()
        super.onDestroy()
    }

    private fun createSilentNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            val channel = NotificationChannel(
                CHANNEL_ID,
                "أذان وتنبيهات الصلاة",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "إشعار مرئي لأذان الصلاة وتنبيه الاستعداد بدون تكرار الصوت"
                enableVibration(false)
                setSound(null, null)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setBypassDnd(true)
            }
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(
        prayerName: String,
        city: String,
        isPreAlert: Boolean,
        preMinutes: Int,
        isTest: Boolean
    ): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPendingIntent = PendingIntent.getActivity(
            this,
            NOTIFICATION_ID,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        )

        val stopIntent = Intent(this, PrayerAlarmReceiver::class.java).apply {
            action = PrayerAlarmReceiver.ACTION_STOP_PRAYER_AUDIO
        }
        val stopPendingIntent = PendingIntent.getBroadcast(
            this,
            NOTIFICATION_ID + 1,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        )

        val title = when {
            isTest && isPreAlert -> "🔔 تجربة تنبيه الاستعداد للصلاة"
            isTest -> "🕌 تجربة صوت الأذان"
            isPreAlert -> "⏳ اقتربت صلاة $prayerName"
            else -> "🕌 حان الآن أذان صلاة $prayerName"
        }

        val body = when {
            isTest -> "تجربة الصوت (يرن حتى في الصامت، واقلب الهاتف لكتمه 🔕)"
            isPreAlert -> "بقي $preMinutes دقيقة على أذان $prayerName.. تأهب بالوضوء والاستعداد 🤲"
            city.isNotEmpty() -> "حي على الصلاة.. حي على الفلاح • أذان $prayerName حسب توقيت $city"
            else -> "حي على الصلاة.. حي على الفلاح • أذان $prayerName"
        }

        val logoBitmap = BitmapFactory.decodeResource(resources, R.mipmap.ic_launcher)

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setLargeIcon(logoBitmap)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(
                NotificationCompat.BigTextStyle()
                    .setBigContentTitle(title)
                    .bigText("$body\n\nاقلب الهاتف لأسفل لكتم الصوت فوراً 🔕")
            )
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setColor(Color.parseColor("#083B29"))
            .setOngoing(true)
            .setContentIntent(openPendingIntent)
            .setFullScreenIntent(openPendingIntent, true)
            .addAction(
                android.R.drawable.ic_media_pause,
                "✕ إيقاف الصوت",
                stopPendingIntent
            )
            .build()
    }

    private fun postSilentInfoNotification(
        prayerName: String,
        isPreAlert: Boolean,
        preMinutes: Int,
        reason: String
    ) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        createSilentNotificationChannel()

        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPendingIntent = PendingIntent.getActivity(
            this,
            SILENCED_NOTIFICATION_ID,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        )

        val title = if (isPreAlert) {
            "⏳ اقتربت صلاة $prayerName"
        } else {
            "🕌 حان الآن أذان صلاة $prayerName"
        }
        val body = if (isPreAlert) {
            "بقي $preMinutes دقيقة على أذان $prayerName • $reason"
        } else {
            "حي على الصلاة.. حي على الفلاح • $reason"
        }

        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setColor(Color.parseColor("#083B29"))
            .setAutoCancel(true)
            .setContentIntent(openPendingIntent)
            .build()

        nm.notify(SILENCED_NOTIFICATION_ID, notification)
    }
}
