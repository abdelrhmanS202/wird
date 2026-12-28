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
 * Foreground mediaPlayback service that owns Wird alarm audio playback, WakeLock,
 * flip-to-silence, and volume-button silencing so playback is never frozen or killed
 * after a BroadcastReceiver returns.
 */
class WirdAudioService : Service() {

    companion object {
        const val ACTION_PLAY_WIRD_ALARM = "com.wird.app.ACTION_PLAY_WIRD_ALARM"
        const val ACTION_STOP_WIRD_ALARM = "com.wird.app.ACTION_STOP_WIRD_ALARM"

        const val EXTRA_RAW_NAME = "raw_name"
        const val EXTRA_CUSTOM_SOUND_PATH = "custom_sound_path"
        const val EXTRA_WIRD_TITLE = "wird_title"
        const val EXTRA_WIRD_TYPE = "wird_type"
        const val EXTRA_RING_ON_SILENT = "ring_on_silent"

        const val ALARM_CHANNEL_ID = "wird_alarm_notification_channel_v7"
        private const val LEGACY_ALARM_CHANNEL_ID = "wird_alarm_notification_channel_v6"
        const val NOTIFICATION_ID = 99999
        const val SILENT_NOTIFICATION_ID = 99998

        @Volatile
        var isPlaying: Boolean = false
            private set

        @Volatile
        private var activeInstance: WirdAudioService? = null

        fun stopPlayback(context: Context? = null) {
            activeInstance?.let { instance ->
                runCatching { instance.stopAndFinish() }
            }
            if (context != null) {
                runCatching {
                    context.applicationContext.stopService(Intent(context.applicationContext, WirdAudioService::class.java))
                }
            }
        }
    }

    private var activeMediaPlayer: MediaPlayer? = null
    private var activeRingtone: Ringtone? = null
    private var activeWakeLock: PowerManager.WakeLock? = null
    private var audioManager: AudioManager? = null
    private var audioFocusRequest: AudioFocusRequest? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val flipMonitor = FlipToSilenceDetector.FlipMonitor()
    private val volumeMonitor = FlipToSilenceDetector.VolumeButtonMonitor()
    private var currentSessionId = 0

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        activeInstance = this
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        activeInstance = this
        createNotificationChannel()

        val action = intent?.action ?: ACTION_PLAY_WIRD_ALARM
        val wirdTitle = intent?.getStringExtra(EXTRA_WIRD_TITLE) ?: "الورد اليومي"
        val wirdType = intent?.getStringExtra(EXTRA_WIRD_TYPE) ?: "general"

        // Always promote to foreground immediately to prevent ForegroundServiceDidNotStartInTimeException
        startForegroundCompat(buildAlarmNotification(wirdTitle, wirdType, includeFullScreenIntent = false))

        if (action == ACTION_STOP_WIRD_ALARM) {
            stopAndFinish()
            return START_NOT_STICKY
        }

        cleanupPlayback()
        currentSessionId++
        val sessionId = currentSessionId

        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
        val rawName = intent?.getStringExtra(EXTRA_RAW_NAME)
            ?: prefs.getString("selected_raw_sound", "wird_tone_1")
            ?: "wird_tone_1"
        val rawCustomPath = intent?.getStringExtra(EXTRA_CUSTOM_SOUND_PATH)
            ?: prefs.getString("wird_custom_sound_path", null)
        val customSoundPath = if (MainActivity.isSafeAppAudioPath(this, rawCustomPath)) rawCustomPath else null
        val ringOnSilent = intent?.getBooleanExtra(EXTRA_RING_ON_SILENT, true) ?: true
        val flipToSilence = prefs.getBoolean("adhan_flip_to_silence", true)

        val am = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        audioManager = am
        val ringerMode = am?.ringerMode ?: AudioManager.RINGER_MODE_NORMAL
        val isDeviceSilent = ringerMode == AudioManager.RINGER_MODE_SILENT
        val isDeviceVibrate = ringerMode == AudioManager.RINGER_MODE_VIBRATE
        val notifVol = am?.getStreamVolume(AudioManager.STREAM_NOTIFICATION) ?: 1

        if (!ringOnSilent && (isDeviceSilent || isDeviceVibrate || notifVol <= 0)) {
            if (isDeviceVibrate) {
                triggerVibration()
            }
            postStandaloneAlarmNotification(wirdTitle, wirdType, includeFullScreenIntent = false)
            stopAndFinish()
            return START_NOT_STICKY
        }

        acquireWakeLock()

        if (flipToSilence) {
            FlipToSilenceDetector.checkIfInitiallyFaceDown(this) { isFaceDown ->
                if (sessionId != currentSessionId) return@checkIfInitiallyFaceDown
                if (isFaceDown) {
                    postStandaloneAlarmNotification(wirdTitle, wirdType, includeFullScreenIntent = false)
                    stopAndFinish()
                } else {
                    updateForegroundNotification(wirdTitle, wirdType, includeFullScreenIntent = true)
                    startPlayback(sessionId, rawName, customSoundPath, ringOnSilent, ringerMode, flipToSilence = true)
                }
            }
        } else {
            updateForegroundNotification(wirdTitle, wirdType, includeFullScreenIntent = true)
            startPlayback(sessionId, rawName, customSoundPath, ringOnSilent, ringerMode, flipToSilence = false)
        }

        return START_NOT_STICKY
    }

    private fun startPlayback(
        sessionId: Int,
        rawName: String,
        customSoundPath: String?,
        ringOnSilent: Boolean,
        ringerMode: Int,
        flipToSilence: Boolean
    ) {
        if (sessionId != currentSessionId) return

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
        triggerVibration()

        val started = tryPlayCustomFile(sessionId, customSoundPath, playbackAttrs) ||
            tryPlayRawResource(sessionId, rawName, playbackAttrs) ||
            tryPlaySystemRingtone(sessionId, playbackAttrs, useAlarmStream)

        if (!started) {
            stopAndFinish()
            return
        }

        isPlaying = true

        if (flipToSilence) {
            flipMonitor.start(this) {
                if (sessionId == currentSessionId) stopAndFinish()
            }
        }
        volumeMonitor.start(this) {
            if (sessionId == currentSessionId) stopAndFinish()
        }
    }

    private fun tryPlayCustomFile(sessionId: Int, path: String?, attrs: AudioAttributes): Boolean {
        if (path.isNullOrEmpty()) return false
        val file = File(path)
        if (!file.exists() || file.length() <= 1024L) return false

        var mp: MediaPlayer? = null
        return try {
            mp = MediaPlayer().apply {
                setAudioAttributes(attrs)
                setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                setDataSource(file.absolutePath)
                setOnPreparedListener { player ->
                    if (sessionId == currentSessionId) {
                        runCatching { player.start() }.onFailure { stopAndFinish() }
                    } else {
                        runCatching { player.release() }
                    }
                }
                setOnCompletionListener {
                    if (sessionId == currentSessionId) stopAndFinish()
                }
                setOnErrorListener { _, _, _ ->
                    if (sessionId == currentSessionId) stopAndFinish()
                    true
                }
                prepareAsync()
            }
            activeMediaPlayer = mp
            mainHandler.postDelayed({ if (sessionId == currentSessionId) stopAndFinish() }, 25_000L)
            true
        } catch (_: Exception) {
            runCatching { mp?.release() }
            false
        }
    }

    private fun tryPlayRawResource(sessionId: Int, rawName: String, attrs: AudioAttributes): Boolean {
        if (rawName == "system" || rawName.isBlank()) return false
        val resId = resources.getIdentifier(rawName, "raw", packageName)
        if (resId == 0) return false

        var mp: MediaPlayer? = null
        return try {
            val started = resources.openRawResourceFd(resId)?.use { afd ->
                mp = MediaPlayer().apply {
                    setAudioAttributes(attrs)
                    setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                    setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    setOnPreparedListener { player ->
                        if (sessionId == currentSessionId) {
                            runCatching { player.start() }.onFailure { stopAndFinish() }
                        } else {
                            runCatching { player.release() }
                        }
                    }
                    setOnCompletionListener {
                        if (sessionId == currentSessionId) stopAndFinish()
                    }
                    setOnErrorListener { _, _, _ ->
                        if (sessionId == currentSessionId) stopAndFinish()
                        true
                    }
                    prepareAsync()
                }
                true
            } ?: false
            if (!started) return false
            activeMediaPlayer = mp
            mainHandler.postDelayed({ if (sessionId == currentSessionId) stopAndFinish() }, 25_000L)
            true
        } catch (_: Exception) {
            runCatching { mp?.release() }
            false
        }
    }

    private fun tryPlaySystemRingtone(sessionId: Int, attrs: AudioAttributes, useAlarmStream: Boolean): Boolean {
        return try {
            val alertUri: Uri? = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            val r = RingtoneManager.getRingtone(this, alertUri) ?: return false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                r.audioAttributes = attrs
            } else {
                @Suppress("DEPRECATION")
                r.streamType = if (useAlarmStream) AudioManager.STREAM_ALARM else AudioManager.STREAM_NOTIFICATION
            }
            r.play()
            activeRingtone = r
            mainHandler.postDelayed({ if (sessionId == currentSessionId) stopAndFinish() }, 6_000L)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun triggerVibration() {
        runCatching {
            val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator ?: return
            val pattern = longArrayOf(0, 500, 250, 500, 250, 600)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(pattern, -1)
            }
        }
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

    private fun abandonAudioFocus() {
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

    private fun acquireWakeLock() {
        runCatching {
            val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
            if (activeWakeLock?.isHeld == true) return
            activeWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "wird:wird_audio_lock").apply {
                acquire(35_000L)
            }
        }
    }

    private fun cleanupPlayback() {
        isPlaying = false
        runCatching { mainHandler.removeCallbacksAndMessages(null) }
        runCatching { flipMonitor.stop() }
        runCatching { volumeMonitor.stop() }
        runCatching { activeMediaPlayer?.stop() }
        runCatching { activeMediaPlayer?.release() }
        activeMediaPlayer = null
        runCatching { activeRingtone?.stop() }
        activeRingtone = null
        runCatching {
            val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            vibrator?.cancel()
        }
        abandonAudioFocus()
        runCatching {
            if (activeWakeLock?.isHeld == true) {
                activeWakeLock?.release()
            }
        }
        activeWakeLock = null
    }

    private fun stopAndFinish() {
        currentSessionId++
        cleanupPlayback()
        stopForegroundCompat()
        stopSelf()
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

    private fun updateForegroundNotification(wirdTitle: String, wirdType: String, includeFullScreenIntent: Boolean) {
        runCatching {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            nm.notify(NOTIFICATION_ID, buildAlarmNotification(wirdTitle, wirdType, includeFullScreenIntent))
        }
    }

    private fun postStandaloneAlarmNotification(wirdTitle: String, wirdType: String, includeFullScreenIntent: Boolean) {
        runCatching {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            nm.notify(SILENT_NOTIFICATION_ID, buildAlarmNotification(wirdTitle, wirdType, includeFullScreenIntent))
        }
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
        if (activeInstance === this) {
            activeInstance = null
        }
        super.onDestroy()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            runCatching { nm.deleteNotificationChannel(LEGACY_ALARM_CHANNEL_ID) }
            val channel = NotificationChannel(
                ALARM_CHANNEL_ID,
                "إشعار منبه الورد اليومي",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "إشعار مرئي لمنبه الورد اليومي يحترم مستوى صوت الهاتف والوضع الصامت"
                enableVibration(false)
                setSound(null, null)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildAlarmNotification(
        wirdTitle: String,
        wirdType: String,
        includeFullScreenIntent: Boolean
    ): Notification {
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)

        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPendingIntent = PendingIntent.getActivity(this, NOTIFICATION_ID, openIntent, piFlags)

        val dismissIntent = Intent(this, WirdAlarmReceiver::class.java).apply {
            action = WirdAlarmReceiver.ACTION_DISMISS_ALARM
        }
        val dismissPendingIntent = PendingIntent.getBroadcast(this, NOTIFICATION_ID + 1, dismissIntent, piFlags)

        val logoBitmap = BitmapFactory.decodeResource(resources, R.mipmap.ic_launcher)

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

        val builder = NotificationCompat.Builder(this, ALARM_CHANNEL_ID)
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
            .addAction(android.R.drawable.ic_menu_agenda, actionLabel, openPendingIntent)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "✕ إيقاف المنبه", dismissPendingIntent)

        if (includeFullScreenIntent) {
            builder.setFullScreenIntent(openPendingIntent, true)
        }

        return builder.build()
    }
}
