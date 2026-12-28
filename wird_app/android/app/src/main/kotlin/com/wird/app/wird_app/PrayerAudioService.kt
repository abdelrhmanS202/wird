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
 * Foreground mediaPlayback service that plays the full Prayer Adhan or Pre-Prayer sound
 * reliably in the background while strictly respecting the device's volume level,
 * Silent/Vibrate mode, and flip-to-silence gesture without ever boosting system volume.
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

        const val CHANNEL_ID = "wird_prayer_playback_silent_v2"
        private const val LEGACY_CHANNEL_ID = "wird_prayer_playback_silent_v1"
        const val NOTIFICATION_ID = 77001
        const val SILENCED_NOTIFICATION_ID = 77002

        @Volatile
        var isPlaying: Boolean = false
            private set

        fun stopPlayback(context: Context) {
            runCatching {
                context.stopService(Intent(context, PrayerAudioService::class.java))
            }
        }
    }

    private var mediaPlayer: MediaPlayer? = null
    private var ringtone: Ringtone? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var audioManager: AudioManager? = null
    private var audioFocusRequest: AudioFocusRequest? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val flipMonitor = FlipToSilenceDetector.FlipMonitor()
    private val volumeMonitor = FlipToSilenceDetector.VolumeButtonMonitor()
    private var currentSessionId = 0

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        createSilentNotificationChannel()

        val prayerKey = intent?.getStringExtra(EXTRA_PRAYER_KEY) ?: ""
        val prayerName = intent?.getStringExtra(EXTRA_PRAYER_NAME) ?: "الصلاة"
        val city = intent?.getStringExtra(EXTRA_CITY) ?: ""
        val isPreAlert = intent?.getBooleanExtra(EXTRA_IS_PRE_ALERT, false) ?: false
        val preMinutes = intent?.getIntExtra(EXTRA_PRE_MINUTES, 15) ?: 15
        val rawSoundPath = intent?.getStringExtra(EXTRA_SOUND_PATH)
        val soundPath = if (MainActivity.isSafeAppAudioPath(this, rawSoundPath)) rawSoundPath else null
        val fallbackRaw = intent?.getStringExtra(EXTRA_FALLBACK_RAW)
            ?: if (isPreAlert) "quran_bismillah" else "azan"
        val soundMode = intent?.getStringExtra(EXTRA_SOUND_MODE) ?: "audio"
        val isTest = intent?.getBooleanExtra(EXTRA_IS_TEST, false) ?: false

        // Always call startForeground immediately without setFullScreenIntent until playback is confirmed
        val initialNotification = buildNotification(
            prayerName = prayerName,
            city = city,
            isPreAlert = isPreAlert,
            preMinutes = preMinutes,
            isTest = isTest,
            includeFullScreenIntent = false
        )
        startForegroundCompat(initialNotification)

        if (intent?.action == ACTION_STOP_PRAYER_AUDIO) {
            cleanupPlayback()
            stopForegroundCompat()
            stopSelf()
            return START_NOT_STICKY
        }

        cleanupPlayback()
        currentSessionId++
        val sessionId = currentSessionId

        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
        val ringOnSilent = prefs.getBoolean("adhan_ring_on_silent", false)
        val flipToSilence = prefs.getBoolean("adhan_flip_to_silence", true)

        val am = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        audioManager = am
        val ringerMode = am?.ringerMode ?: AudioManager.RINGER_MODE_NORMAL
        val isDeviceSilent = ringerMode == AudioManager.RINGER_MODE_SILENT
        val isDeviceVibrate = ringerMode == AudioManager.RINGER_MODE_VIBRATE
        val notifVol = am?.getStreamVolume(AudioManager.STREAM_NOTIFICATION) ?: 1

        // Strictly respect device Silent / Vibrate / muted notification volume unless user opted into ringOnSilent.
        if (!ringOnSilent && (isDeviceSilent || isDeviceVibrate || notifVol <= 0)) {
            if (isDeviceVibrate) {
                triggerGentleVibration(isPreAlert)
            }
            val reason = when {
                isDeviceSilent -> "الهاتف في الوضع الصامت"
                isDeviceVibrate -> "الهاتف في وضع الاهتزاز"
                else -> "صوت التنبيهات في الهاتف مكتوم"
            }
            postSilentInfoNotification(
                prayerName = prayerName,
                isPreAlert = isPreAlert,
                preMinutes = preMinutes,
                reason = reason
            )
            cleanupPlayback()
            stopForegroundCompat()
            stopSelf()
            return START_NOT_STICKY
        }

        acquireWakeLock()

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
                    promoteNotificationWithFullScreenIntent(prayerName, city, isPreAlert, preMinutes, isTest)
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
            promoteNotificationWithFullScreenIntent(prayerName, city, isPreAlert, preMinutes, isTest)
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

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun promoteNotificationWithFullScreenIntent(
        prayerName: String,
        city: String,
        isPreAlert: Boolean,
        preMinutes: Int,
        isTest: Boolean
    ) {
        runCatching {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            nm.notify(
                NOTIFICATION_ID,
                buildNotification(
                    prayerName = prayerName,
                    city = city,
                    isPreAlert = isPreAlert,
                    preMinutes = preMinutes,
                    isTest = isTest,
                    includeFullScreenIntent = true
                )
            )
        }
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

        val ringerMode = audioManager?.ringerMode ?: AudioManager.RINGER_MODE_NORMAL
        val notifVol = audioManager?.getStreamVolume(AudioManager.STREAM_NOTIFICATION) ?: 1
        val useAlarmStream = ringOnSilent && (ringerMode != AudioManager.RINGER_MODE_NORMAL || notifVol <= 0)

        val playbackAttrs = AudioAttributes.Builder()
            .setUsage(
                if (useAlarmStream) AudioAttributes.USAGE_ALARM
                else AudioAttributes.USAGE_NOTIFICATION
            )
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        requestPlaybackAudioFocus(playbackAttrs, useAlarmStream)

        val started = playResolvedAudio(
            sessionId = sessionId,
            prayerKey = prayerKey,
            prayerName = prayerName,
            soundPath = soundPath,
            fallbackRaw = fallbackRaw,
            soundMode = soundMode,
            isPreAlert = isPreAlert,
            alarmAttrs = playbackAttrs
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
        sessionId: Int,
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
            if (tryPlayRawResource(sessionId, "fagr", alarmAttrs, maxDurationMs)) {
                return true
            }
            return FajrPreAlertPlayer.speak(this, prayerKey, prayerName, alarmAttrs) {
                if (sessionId == currentSessionId) finishPlaybackAndStop()
            }
        }
        if (isPreAlert && (soundMode == "prayer_name_voice" || fallbackRaw == "prayer_name_voice")) {
            return FajrPreAlertPlayer.speak(this, prayerKey, prayerName, alarmAttrs) {
                if (sessionId == currentSessionId) finishPlaybackAndStop()
            }
        }

        // 1. System default ringtone/alarm mode
        if (soundMode == "system") {
            return playSystemSound(sessionId, alarmAttrs, if (isPreAlert) 6_000L else 15_000L)
        }

        // 2. Custom or cached local file path (already validated via isSafeAppAudioPath)
        if (!soundPath.isNullOrEmpty()) {
            val file = File(soundPath)
            if (file.exists() && file.length() > 1024L) {
                if (tryPlayFile(sessionId, file.absolutePath, alarmAttrs, maxDurationMs)) {
                    return true
                }
            }
        }

        // 3. Bundled res/raw resource fallback (guaranteed offline)
        if (tryPlayRawResource(sessionId, fallbackRaw, alarmAttrs, maxDurationMs)) {
            return true
        }

        // 4. Last-resort fallback to bundled azan.mp3 or system alarm
        if (fallbackRaw != "azan" && tryPlayRawResource(sessionId, "azan", alarmAttrs, maxDurationMs)) {
            return true
        }
        return playSystemSound(sessionId, alarmAttrs, 10_000L)
    }

    private fun tryPlayFile(
        sessionId: Int,
        path: String,
        alarmAttrs: AudioAttributes,
        maxDurationMs: Long
    ): Boolean {
        var mp: MediaPlayer? = null
        return try {
            mp = MediaPlayer().apply {
                setAudioAttributes(alarmAttrs)
                setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                setDataSource(path)
                setOnPreparedListener { player ->
                    if (sessionId == currentSessionId) {
                        runCatching { player.start() }.onFailure { finishPlaybackAndStop() }
                    } else {
                        runCatching { player.release() }
                    }
                }
                setOnCompletionListener {
                    if (sessionId == currentSessionId) finishPlaybackAndStop()
                }
                setOnErrorListener { _, _, _ ->
                    if (sessionId == currentSessionId) finishPlaybackAndStop()
                    true
                }
                prepareAsync()
            }
            mediaPlayer = mp
            mainHandler.postDelayed({ if (sessionId == currentSessionId) finishPlaybackAndStop() }, maxDurationMs)
            true
        } catch (e: Exception) {
            runCatching { mp?.release() }
            e.printStackTrace()
            false
        }
    }

    private fun tryPlayRawResource(
        sessionId: Int,
        rawName: String,
        alarmAttrs: AudioAttributes,
        maxDurationMs: Long
    ): Boolean {
        val resId = resources.getIdentifier(rawName, "raw", packageName)
        if (resId == 0) return false
        var mp: MediaPlayer? = null
        return try {
            val prepared = resources.openRawResourceFd(resId)?.use { afd ->
                mp = MediaPlayer().apply {
                    setAudioAttributes(alarmAttrs)
                    setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                    setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    setOnPreparedListener { player ->
                        if (sessionId == currentSessionId) {
                            runCatching { player.start() }.onFailure { finishPlaybackAndStop() }
                        } else {
                            runCatching { player.release() }
                        }
                    }
                    setOnCompletionListener {
                        if (sessionId == currentSessionId) finishPlaybackAndStop()
                    }
                    setOnErrorListener { _, _, _ ->
                        if (sessionId == currentSessionId) finishPlaybackAndStop()
                        true
                    }
                    prepareAsync()
                }
                true
            } ?: false
            if (!prepared) return false
            mediaPlayer = mp
            mainHandler.postDelayed({ if (sessionId == currentSessionId) finishPlaybackAndStop() }, maxDurationMs)
            true
        } catch (e: Exception) {
            runCatching { mp?.release() }
            e.printStackTrace()
            false
        }
    }

    private fun playSystemSound(sessionId: Int, alarmAttrs: AudioAttributes, durationMs: Long): Boolean {
        return try {
            val alertUri: Uri? = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            val r = RingtoneManager.getRingtone(this, alertUri) ?: return false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                r.audioAttributes = alarmAttrs
            } else {
                @Suppress("DEPRECATION")
                r.streamType = if (alarmAttrs.usage == AudioAttributes.USAGE_ALARM) {
                    AudioManager.STREAM_ALARM
                } else {
                    AudioManager.STREAM_NOTIFICATION
                }
            }
            r.play()
            ringtone = r
            mainHandler.postDelayed({ if (sessionId == currentSessionId) finishPlaybackAndStop() }, durationMs)
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    private fun finishPlaybackAndStop() {
        currentSessionId++
        cleanupPlayback()
        stopForegroundCompat()
        stopSelf()
    }

    private fun requestPlaybackAudioFocus(attrs: AudioAttributes, useAlarmStream: Boolean) {
        val am = audioManager ?: return
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(attrs)
                    .setAcceptsDelayedFocusGain(false)
                    .setOnAudioFocusChangeListener { }
                    .build()
                am.requestAudioFocus(req)
                audioFocusRequest = req
            } else {
                @Suppress("DEPRECATION")
                val stream = if (useAlarmStream) AudioManager.STREAM_ALARM else AudioManager.STREAM_NOTIFICATION
                am.requestAudioFocus(null, stream, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            }
        }
    }

    private fun abandonAlarmAudioFocus() {
        val am = audioManager ?: return
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                audioFocusRequest?.let { am.abandonAudioFocusRequest(it) }
                audioFocusRequest = null
            } else {
                @Suppress("DEPRECATION")
                am.abandonAudioFocus(null)
            }
        }
    }

    private fun triggerGentleVibration(isPreAlert: Boolean) {
        runCatching {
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
        }
    }

    private fun acquireWakeLock() {
        runCatching {
            val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
            if (wakeLock?.isHeld == true) return
            wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "wird:prayer_audio_lock").apply {
                acquire(320_000L)
            }
        }
    }

    private fun releaseWakeLock() {
        runCatching {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        }
        wakeLock = null
    }

    private fun cleanupPlayback() {
        isPlaying = false
        runCatching { mainHandler.removeCallbacksAndMessages(null) }
        runCatching { flipMonitor.stop() }
        runCatching { volumeMonitor.stop() }
        runCatching { mediaPlayer?.stop() }
        runCatching { mediaPlayer?.release() }
        mediaPlayer = null
        runCatching { ringtone?.stop() }
        ringtone = null
        runCatching { FajrPreAlertPlayer.stop() }
        runCatching {
            val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            vibrator?.cancel()
        }
        abandonAlarmAudioFocus()
        releaseWakeLock()
    }

    private fun stopForegroundCompat() {
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
        }
    }

    override fun onDestroy() {
        cleanupPlayback()
        super.onDestroy()
    }

    private fun createSilentNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            runCatching { nm.deleteNotificationChannel(LEGACY_CHANNEL_ID) }
            val channel = NotificationChannel(
                CHANNEL_ID,
                "أذان وتنبيهات الصلاة",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "إشعار مرئي لأذان الصلاة وتنبيه الاستعداد يحترم وضع الهاتف ومستوى صوته"
                enableVibration(false)
                setSound(null, null)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(
        prayerName: String,
        city: String,
        isPreAlert: Boolean,
        preMinutes: Int,
        isTest: Boolean,
        includeFullScreenIntent: Boolean
    ): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val openPendingIntent = PendingIntent.getActivity(this, NOTIFICATION_ID, openIntent, piFlags)

        val stopIntent = Intent(this, PrayerAlarmReceiver::class.java).apply {
            action = PrayerAlarmReceiver.ACTION_STOP_PRAYER_AUDIO
        }
        val stopPendingIntent = PendingIntent.getBroadcast(this, NOTIFICATION_ID + 1, stopIntent, piFlags)

        val title = when {
            isTest && isPreAlert -> "🔔 تجربة تنبيه الاستعداد للصلاة"
            isTest -> "🕌 تجربة صوت الأذان"
            isPreAlert -> "⏳ اقتربت صلاة $prayerName"
            else -> "🕌 حان الآن أذان صلاة $prayerName"
        }

        val body = when {
            isTest -> "تجربة الصوت (يحترم مستوى صوت الهاتف والوضع الصامت، واقلب الهاتف لكتمه 🔕)"
            isPreAlert -> "بقي $preMinutes دقيقة على أذان $prayerName.. تأهب بالوضوء والاستعداد 🤲"
            city.isNotEmpty() -> "حي على الصلاة.. حي على الفلاح • أذان $prayerName حسب توقيت $city"
            else -> "حي على الصلاة.. حي على الفلاح • أذان $prayerName"
        }

        val logoBitmap = BitmapFactory.decodeResource(resources, R.mipmap.ic_launcher)

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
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
            .addAction(
                android.R.drawable.ic_media_pause,
                "✕ إيقاف الصوت",
                stopPendingIntent
            )

        if (includeFullScreenIntent) {
            builder.setFullScreenIntent(openPendingIntent, true)
        }

        return builder.build()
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
