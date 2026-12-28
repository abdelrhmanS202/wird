package com.wird.app.wird_app

import android.content.Context
import android.database.ContentObserver
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.abs

/**
 * Detects whether the device is placed face-down ("قلب التليفون") using the accelerometer,
 * and monitors hardware volume button presses without registering any exported BroadcastReceiver.
 */
object FlipToSilenceDetector {

    private const val FACE_DOWN_Z_THRESHOLD = -7.2f
    private const val MAX_TILT_XY = 6.0f

    fun isFaceDownValues(values: FloatArray): Boolean {
        if (values.size < 3) return false
        val x = values[0]
        val y = values[1]
        val z = values[2]
        return z <= FACE_DOWN_Z_THRESHOLD && abs(x) < MAX_TILT_XY && abs(y) < MAX_TILT_XY
    }

    /**
     * Samples the accelerometer briefly (up to [timeoutMs]) to determine if the phone is
     * currently lying face-down before starting playback. Thread-safe via AtomicBoolean.
     */
    fun checkIfInitiallyFaceDown(
        context: Context,
        timeoutMs: Long = 280L,
        onResult: (Boolean) -> Unit
    ) {
        val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val accel = sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        if (sensorManager == null || accel == null) {
            onResult(false)
            return
        }

        val mainHandler = Handler(Looper.getMainLooper())
        val completed = AtomicBoolean(false)
        val sampleCount = AtomicInteger(0)
        val lastFaceDown = AtomicBoolean(false)

        lateinit var listener: SensorEventListener

        val finish = { result: Boolean ->
            if (completed.compareAndSet(false, true)) {
                runCatching { sensorManager.unregisterListener(listener) }
                mainHandler.removeCallbacksAndMessages(null)
                mainHandler.post { onResult(result) }
            }
        }

        listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent?) {
                if (event == null || completed.get()) return
                val count = sampleCount.incrementAndGet()
                val faceDown = isFaceDownValues(event.values)
                lastFaceDown.set(faceDown)
                if (count >= 2) {
                    finish(faceDown)
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }

        try {
            val registered = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
                sensorManager.registerListener(listener, accel, SensorManager.SENSOR_DELAY_FASTEST, 0)
            } else {
                sensorManager.registerListener(listener, accel, SensorManager.SENSOR_DELAY_FASTEST)
            }
            if (!registered) {
                finish(false)
                return
            }
        } catch (_: Exception) {
            finish(false)
            return
        }

        mainHandler.postDelayed({
            finish(if (sampleCount.get() > 0) lastFaceDown.get() else false)
        }, timeoutMs)
    }

    class FlipMonitor {
        private var sensorManager: SensorManager? = null
        private var listener: SensorEventListener? = null
        @Volatile
        private var isRunning = false

        fun start(context: Context, onFlippedFaceDown: () -> Unit) {
            stop()
            val sm = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return
            val accel = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) ?: return

            sensorManager = sm
            isRunning = true
            val startedAt = SystemClock.elapsedRealtime()
            val mainHandler = Handler(Looper.getMainLooper())
            var consecutiveFaceDown = 0
            val triggered = AtomicBoolean(false)

            val sel = object : SensorEventListener {
                override fun onSensorChanged(event: SensorEvent?) {
                    if (!isRunning || triggered.get() || event == null) return
                    // Small grace period right when playback starts to avoid initial motion artifacts
                    if (SystemClock.elapsedRealtime() - startedAt < 300L) return

                    if (isFaceDownValues(event.values)) {
                        consecutiveFaceDown++
                        if (consecutiveFaceDown >= 4 && triggered.compareAndSet(false, true)) {
                            stop()
                            mainHandler.post { onFlippedFaceDown() }
                        }
                    } else {
                        consecutiveFaceDown = 0
                    }
                }

                override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
            }

            listener = sel
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
                    sm.registerListener(sel, accel, SensorManager.SENSOR_DELAY_GAME, 0)
                } else {
                    sm.registerListener(sel, accel, SensorManager.SENSOR_DELAY_GAME)
                }
            } catch (_: Exception) {
                stop()
            }
        }

        fun stop() {
            isRunning = false
            val sm = sensorManager
            val sel = listener
            if (sm != null && sel != null) {
                runCatching { sm.unregisterListener(sel) }
            }
            listener = null
            sensorManager = null
        }
    }

    /**
     * Monitors system volume changes via ContentObserver on Settings.System.CONTENT_URI
     * (zero exported BroadcastReceivers) so pressing Volume Up/Down immediately silences
     * active Adhan/Wird alarms without allowing third-party apps to spoof silence broadcasts.
     */
    class VolumeButtonMonitor {
        private var appContext: Context? = null
        private var observer: ContentObserver? = null
        @Volatile
        private var isRunning = false

        fun start(context: Context, onVolumeButtonPressed: () -> Unit) {
            stop()
            val ctx = context.applicationContext ?: return
            val am = ctx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return

            appContext = ctx
            isRunning = true
            val startedAt = SystemClock.elapsedRealtime()
            val mainHandler = Handler(Looper.getMainLooper())
            val triggered = AtomicBoolean(false)

            val trackedStreams = intArrayOf(
                AudioManager.STREAM_ALARM,
                AudioManager.STREAM_NOTIFICATION,
                AudioManager.STREAM_RING,
                AudioManager.STREAM_MUSIC
            )
            val initialVolumes = IntArray(trackedStreams.size) { idx ->
                runCatching { am.getStreamVolume(trackedStreams[idx]) }.getOrDefault(-1)
            }

            val contentObserver = object : ContentObserver(mainHandler) {
                override fun onChange(selfChange: Boolean) {
                    handleChange(null)
                }

                override fun onChange(selfChange: Boolean, uri: Uri?) {
                    handleChange(uri)
                }

                private fun handleChange(uri: Uri?) {
                    if (!isRunning || triggered.get()) return
                    if (SystemClock.elapsedRealtime() - startedAt < 350L) return

                    val uriLooksLikeVolume = uri?.toString()?.contains("volume", ignoreCase = true) == true
                    var volumeChanged = false
                    for (i in trackedStreams.indices) {
                        val current = runCatching { am.getStreamVolume(trackedStreams[i]) }.getOrDefault(-1)
                        if (current != initialVolumes[i]) {
                            volumeChanged = true
                            break
                        }
                    }

                    if ((volumeChanged || uriLooksLikeVolume) && triggered.compareAndSet(false, true)) {
                        stop()
                        mainHandler.post { onVolumeButtonPressed() }
                    }
                }
            }

            observer = contentObserver
            try {
                ctx.contentResolver.registerContentObserver(
                    Settings.System.CONTENT_URI,
                    true,
                    contentObserver
                )
            } catch (_: Exception) {
                stop()
            }
        }

        fun stop() {
            isRunning = false
            val ctx = appContext
            val obs = observer
            if (ctx != null && obs != null) {
                runCatching { ctx.contentResolver.unregisterContentObserver(obs) }
            }
            observer = null
            appContext = null
        }
    }
}
