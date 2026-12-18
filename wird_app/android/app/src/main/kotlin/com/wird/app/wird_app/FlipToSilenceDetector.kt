package com.wird.app.wird_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import androidx.core.content.ContextCompat
import kotlin.math.abs

/**
 * Detects whether the device is placed face-down ("قلب التليفون") using the accelerometer.
 * Supports both an initial snapshot check before starting audio and continuous monitoring
 * during playback so flipping the phone face-down immediately silences the Adhan/alarm.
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
     * currently lying face-down before starting playback.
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
        var completed = false
        var sampleCount = 0
        var lastFaceDown = false

        lateinit var listener: SensorEventListener

        val finish = { result: Boolean ->
            if (!completed) {
                completed = true
                try {
                    sensorManager.unregisterListener(listener)
                } catch (_: Exception) {}
                mainHandler.removeCallbacksAndMessages(null)
                mainHandler.post { onResult(result) }
            }
        }

        listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent?) {
                if (event == null || completed) return
                sampleCount++
                lastFaceDown = isFaceDownValues(event.values)
                if (sampleCount >= 2) {
                    finish(lastFaceDown)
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
            finish(if (sampleCount > 0) lastFaceDown else false)
        }, timeoutMs)
    }

    class FlipMonitor {
        private var sensorManager: SensorManager? = null
        private var listener: SensorEventListener? = null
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
            var triggered = false

            val sel = object : SensorEventListener {
                override fun onSensorChanged(event: SensorEvent?) {
                    if (!isRunning || triggered || event == null) return
                    // Small grace period right when playback starts to avoid initial motion artifacts
                    if (SystemClock.elapsedRealtime() - startedAt < 300L) return

                    if (isFaceDownValues(event.values)) {
                        consecutiveFaceDown++
                        if (consecutiveFaceDown >= 4) {
                            triggered = true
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
                try {
                    sm.unregisterListener(sel)
                } catch (_: Exception) {}
            }
            listener = null
            sensorManager = null
        }
    }

    /**
     * Monitors system volume button presses (Up/Down) via VOLUME_CHANGED_ACTION
     * so pressing either volume button immediately silences active Adhan/Wird alarms
     * even when the screen is locked or the app is in the background.
     */
    class VolumeButtonMonitor {
        private var appContext: Context? = null
        private var receiver: BroadcastReceiver? = null
        private var isRunning = false

        fun start(context: Context, onVolumeButtonPressed: () -> Unit) {
            stop()
            val ctx = context.applicationContext ?: return
            appContext = ctx
            isRunning = true
            val startedAt = SystemClock.elapsedRealtime()
            val mainHandler = Handler(Looper.getMainLooper())
            var triggered = false

            val br = object : BroadcastReceiver() {
                override fun onReceive(c: Context?, intent: Intent?) {
                    if (!isRunning || triggered) return
                    if (intent?.action != "android.media.VOLUME_CHANGED_ACTION") return
                    // Ignore programmatic volume boost right when playback starts
                    if (SystemClock.elapsedRealtime() - startedAt < 350L) return

                    triggered = true
                    stop()
                    mainHandler.post { onVolumeButtonPressed() }
                }
            }

            receiver = br
            try {
                ContextCompat.registerReceiver(
                    ctx,
                    br,
                    IntentFilter("android.media.VOLUME_CHANGED_ACTION"),
                    ContextCompat.RECEIVER_EXPORTED
                )
            } catch (_: Exception) {
                stop()
            }
        }

        fun stop() {
            isRunning = false
            val ctx = appContext
            val br = receiver
            if (ctx != null && br != null) {
                try {
                    ctx.unregisterReceiver(br)
                } catch (_: Exception) {}
            }
            receiver = null
            appContext = null
        }
    }
}
