package com.wird.app.wird_app

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.OpenableColumns
import android.provider.Settings
import android.view.KeyEvent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.EventChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.wird.app.wird_app.protection.ProtectionChannelHandler
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (event.action == KeyEvent.ACTION_DOWN &&
            (event.keyCode == KeyEvent.KEYCODE_VOLUME_UP || event.keyCode == KeyEvent.KEYCODE_VOLUME_DOWN)
        ) {
            if (PrayerAudioService.isPlaying || WirdAlarmReceiver.isPlaying) {
                if (PrayerAudioService.isPlaying) {
                    PrayerAudioService.stopPlayback(this)
                }
                if (WirdAlarmReceiver.isPlaying) {
                    WirdAlarmReceiver.stopAlarm()
                }
                return true
            }
        }
        return super.dispatchKeyEvent(event)
    }
    private val CHANNEL = "com.wird.app/system_permissions"
    private val COMPASS_CHANNEL = "com.wird.app/compass"
    private var pendingAudioPickResult: MethodChannel.Result? = null
    private var pendingAudioPickSlot: String = "azan"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Register Compass Live Heading Event Channel
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, COMPASS_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler, SensorEventListener {
                private var sensorManager: SensorManager? = null
                private var rotationSensor: Sensor? = null
                private var eventSink: EventChannel.EventSink? = null

                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    sensorManager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
                    rotationSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
                        ?: sensorManager?.getDefaultSensor(Sensor.TYPE_ORIENTATION)

                    if (rotationSensor != null) {
                        sensorManager?.registerListener(this, rotationSensor, SensorManager.SENSOR_DELAY_UI)
                    } else {
                        eventSink?.error("NO_SENSOR", "Orientation sensor not available", null)
                    }
                }

                override fun onCancel(arguments: Any?) {
                    sensorManager?.unregisterListener(this)
                    sensorManager = null
                    rotationSensor = null
                    eventSink = null
                }

                override fun onSensorChanged(event: SensorEvent?) {
                    if (event == null) return
                    val sink = eventSink ?: return

                    var azimuth = 0f
                    if (event.sensor.type == Sensor.TYPE_ROTATION_VECTOR) {
                        val rotationMatrix = FloatArray(9)
                        SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
                        val orientation = FloatArray(3)
                        SensorManager.getOrientation(rotationMatrix, orientation)
                        azimuth = Math.toDegrees(orientation[0].toDouble()).toFloat()
                    } else if (event.sensor.type == Sensor.TYPE_ORIENTATION) {
                        azimuth = event.values[0]
                    }

                    azimuth = (azimuth + 360f) % 360f
                    sink.success(azimuth.toDouble())
                }

                override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
            }
        )

        // Register Protection System Platform Channel Handler
        ProtectionChannelHandler(this, flutterEngine.dartExecutor.binaryMessenger)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkPermissions" -> {
                    val status = mapOf(
                        "usageStats" to hasUsageStatsPermission(),
                        "overlay" to hasOverlayPermission(),
                        "batteryOptimization" to isIgnoringBatteryOptimizations(),
                        "socialGuardRunning" to SocialMediaGuardService.isRunning
                    )
                    result.success(status)
                }
                "startSocialGuard" -> {
                    try {
                        SocialMediaGuardService.startService(this)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SERVICE_ERROR", e.message, null)
                    }
                }
                "stopSocialGuard" -> {
                    try {
                        SocialMediaGuardService.stopService(this)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SERVICE_ERROR", e.message, null)
                    }
                }
                "isSocialGuardRunning" -> {
                    result.success(SocialMediaGuardService.isRunning)
                }
                "testSocialReminder" -> {
                    try {
                        SocialMediaGuardService.triggerTestAlert(this)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ALERT_ERROR", e.message, null)
                    }
                }
                "scheduleNativeTestAlarm" -> {
                    try {
                        val seconds = (call.argument<Int>("seconds") ?: 10).toLong()
                        val rawName = call.argument<String>("rawName")
                        val wirdTitle = call.argument<String>("wirdTitle")
                        val wirdType = call.argument<String>("wirdType")
                        val customSoundPath = call.argument<String>("customSoundPath")
                        WirdAlarmReceiver.scheduleAlarm(
                            context = this,
                            seconds = seconds,
                            rawName = rawName,
                            wirdTitle = wirdTitle,
                            wirdType = wirdType,
                            customSoundPath = customSoundPath
                        )
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ALARM_ERROR", e.message, null)
                    }
                }
                "scheduleWirdAudioAlarm" -> {
                    try {
                        val alarmId = call.argument<Int>("alarmId") ?: 70001
                        val triggerAtMillis = call.argument<Long>("triggerAtMillis") ?: System.currentTimeMillis()
                        val rawName = call.argument<String>("rawName")
                        val wirdTitle = call.argument<String>("wirdTitle")
                        val wirdType = call.argument<String>("wirdType")
                        val customSoundPath = call.argument<String>("customSoundPath")
                        val ringOnSilent = call.argument<Boolean>("ringOnSilent") ?: true
                        val boostVolume = call.argument<Boolean>("boostVolume") ?: false
                        WirdAlarmReceiver.scheduleExactWirdAlarm(
                            context = this,
                            alarmId = alarmId,
                            triggerAtMillis = triggerAtMillis,
                            rawName = rawName,
                            wirdTitle = wirdTitle,
                            wirdType = wirdType,
                            customSoundPath = customSoundPath,
                            ringOnSilent = ringOnSilent,
                            boostVolume = boostVolume
                        )
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ALARM_ERROR", e.message, null)
                    }
                }
                "cancelWirdAudioAlarm" -> {
                    try {
                        val alarmId = call.argument<Int>("alarmId") ?: 70001
                        WirdAlarmReceiver.cancelExactWirdAlarm(this, alarmId)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ALARM_ERROR", e.message, null)
                    }
                }
                "saveWirdCustomSoundPath" -> {
                    val path = call.argument<String>("path") ?: ""
                    val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                    prefs.edit().putString("wird_custom_sound_path", path).apply()
                    result.success(true)
                }
                "stopAlarm" -> {
                    WirdAlarmReceiver.stopAlarm()
                    result.success(true)
                }
                "scheduleSleepReminder" -> {
                    try {
                        val triggerAtMillis = (call.argument<Number>("triggerAtMillis")?.toLong())
                            ?: (System.currentTimeMillis() + 60_000L)
                        val snoozeMinutes = (call.argument<Int>("snoozeMinutes") ?: 10).coerceIn(5, 30)
                        val title = call.argument<String>("title") ?: "موعد النوم والسكينة 🌙"
                        SleepWirdAlarmReceiver.scheduleSleepReminder(this, triggerAtMillis, snoozeMinutes, title)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SLEEP_ALARM_ERROR", e.message, null)
                    }
                }
                "cancelSleepReminder" -> {
                    SleepWirdAlarmReceiver.cancelSleepReminder(this)
                    result.success(true)
                }
                "updateSocialGuardConfig" -> {
                    try {
                        val blockDuringWird = call.argument<Boolean>("blockDuringWird") ?: true
                        val blockDuringPrayer = call.argument<Boolean>("blockDuringPrayer") ?: true
                        val reminderIntervalMinutes = (call.argument<Int>("reminderIntervalMinutes") ?: 15).coerceIn(1, 40)
                        val wirdWindows = call.argument<List<Map<String, Any>>>("wirdWindows")
                        val prayerWindows = call.argument<List<Map<String, Any>>>("prayerWindows")

                        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                        val editor = prefs.edit()
                        editor.putBoolean("block_social_during_wird", blockDuringWird)
                        editor.putBoolean("block_social_during_prayer", blockDuringPrayer)
                        editor.putInt("social_reminder_interval_minutes", reminderIntervalMinutes)

                        if (wirdWindows != null) {
                            val wirdJsonArray = org.json.JSONArray()
                            for (item in wirdWindows) {
                                wirdJsonArray.put(org.json.JSONObject(item))
                            }
                            editor.putString("wird_windows_json", wirdJsonArray.toString())

                            // If no active sleep wird remains, clear sleep confirmation & cancel sleep snooze
                            val hasSleep = wirdWindows.any { it["type"] == "sleep" }
                            if (!hasSleep) {
                                editor.remove("sleep_block_confirmed_date")
                                SleepWirdAlarmReceiver.cancelSleepReminder(this)
                            }
                        }

                        if (prayerWindows != null && prayerWindows.isNotEmpty()) {
                            val prayerJsonArray = org.json.JSONArray()
                            for (item in prayerWindows) {
                                prayerJsonArray.put(org.json.JSONObject(item))
                            }
                            editor.putString("prayer_windows_json", prayerJsonArray.toString())
                        }

                        editor.apply()

                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "setSelectedRingtone" -> {
                    try {
                        val rawName = call.argument<String>("rawName") ?: "quran_bismillah"
                        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                        prefs.edit().putString("selected_raw_sound", rawName).apply()
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "playSystemAlarmPreview" -> {
                    try {
                        WirdAlarmReceiver.stopAlarm()
                        val alertUri = android.media.RingtoneManager.getDefaultUri(android.media.RingtoneManager.TYPE_ALARM)
                            ?: android.media.RingtoneManager.getDefaultUri(android.media.RingtoneManager.TYPE_NOTIFICATION)
                        val r = android.media.RingtoneManager.getRingtone(this, alertUri)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                            r?.audioAttributes = AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_ALARM)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                .build()
                        }
                        r?.play()
                        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({ r?.stop() }, 3000)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "schedulePrayerAlarms" -> {
                    try {
                        val alarms = call.argument<List<Map<String, Any>>>("alarms") ?: emptyList()
                        val azanSoundPath = call.argument<String>("azanSoundPath")
                        val azanFallbackRaw = call.argument<String>("azanFallbackRaw") ?: "azan"
                        val azanSoundMode = call.argument<String>("azanSoundMode") ?: "audio"
                        val fajrAzanSoundPath = call.argument<String>("fajrAzanSoundPath")
                        val fajrAzanFallbackRaw = call.argument<String>("fajrAzanFallbackRaw") ?: "azan"
                        val fajrAzanSoundMode = call.argument<String>("fajrAzanSoundMode") ?: "audio"
                        val preSoundPath = call.argument<String>("preSoundPath")
                        val preFallbackRaw = call.argument<String>("preFallbackRaw") ?: "quran_bismillah"
                        val preSoundMode = call.argument<String>("preSoundMode") ?: "audio"
                        val fajrPreSoundPath = call.argument<String>("fajrPreSoundPath")
                        val fajrPreFallbackRaw = call.argument<String>("fajrPreFallbackRaw") ?: "fagr"
                        val fajrPreSoundMode = call.argument<String>("fajrPreSoundMode") ?: "audio"
                        val ringOnSilent = call.argument<Boolean>("ringOnSilent") ?: true
                        val flipToSilence = call.argument<Boolean>("flipToSilence") ?: true

                        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                        prefs.edit()
                            .putBoolean("adhan_ring_on_silent", ringOnSilent)
                            .putBoolean("adhan_flip_to_silence", flipToSilence)
                            .apply()

                        PrayerAlarmReceiver.saveSoundConfigs(
                            context = this,
                            azanSoundPath = azanSoundPath,
                            azanFallbackRaw = azanFallbackRaw,
                            azanSoundMode = azanSoundMode,
                            fajrAzanSoundPath = fajrAzanSoundPath,
                            fajrAzanFallbackRaw = fajrAzanFallbackRaw,
                            fajrAzanSoundMode = fajrAzanSoundMode,
                            preSoundPath = preSoundPath,
                            preFallbackRaw = preFallbackRaw,
                            preSoundMode = preSoundMode,
                            fajrPreSoundPath = fajrPreSoundPath,
                            fajrPreFallbackRaw = fajrPreFallbackRaw,
                            fajrPreSoundMode = fajrPreSoundMode
                        )
                        PrayerAlarmReceiver.scheduleAll(this, alarms)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("PRAYER_ALARM_ERROR", e.message, null)
                    }
                }
                "updatePrayerSoundConfig" -> {
                    try {
                        val azanSoundPath = call.argument<String>("azanSoundPath")
                        val azanFallbackRaw = call.argument<String>("azanFallbackRaw") ?: "azan"
                        val azanSoundMode = call.argument<String>("azanSoundMode") ?: "audio"
                        val fajrAzanSoundPath = call.argument<String>("fajrAzanSoundPath")
                        val fajrAzanFallbackRaw = call.argument<String>("fajrAzanFallbackRaw") ?: "azan"
                        val fajrAzanSoundMode = call.argument<String>("fajrAzanSoundMode") ?: "audio"
                        val preSoundPath = call.argument<String>("preSoundPath")
                        val preFallbackRaw = call.argument<String>("preFallbackRaw") ?: "quran_bismillah"
                        val preSoundMode = call.argument<String>("preSoundMode") ?: "audio"
                        val fajrPreSoundPath = call.argument<String>("fajrPreSoundPath")
                        val fajrPreFallbackRaw = call.argument<String>("fajrPreFallbackRaw") ?: "fagr"
                        val fajrPreSoundMode = call.argument<String>("fajrPreSoundMode") ?: "audio"
                        val ringOnSilent = call.argument<Boolean>("ringOnSilent") ?: true
                        val flipToSilence = call.argument<Boolean>("flipToSilence") ?: true

                        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                        prefs.edit()
                            .putBoolean("adhan_ring_on_silent", ringOnSilent)
                            .putBoolean("adhan_flip_to_silence", flipToSilence)
                            .apply()

                        PrayerAlarmReceiver.saveSoundConfigs(
                            context = this,
                            azanSoundPath = azanSoundPath,
                            azanFallbackRaw = azanFallbackRaw,
                            azanSoundMode = azanSoundMode,
                            fajrAzanSoundPath = fajrAzanSoundPath,
                            fajrAzanFallbackRaw = fajrAzanFallbackRaw,
                            fajrAzanSoundMode = fajrAzanSoundMode,
                            preSoundPath = preSoundPath,
                            preFallbackRaw = preFallbackRaw,
                            preSoundMode = preSoundMode,
                            fajrPreSoundPath = fajrPreSoundPath,
                            fajrPreFallbackRaw = fajrPreFallbackRaw,
                            fajrPreSoundMode = fajrPreSoundMode
                        )
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("PRAYER_SOUND_ERROR", e.message, null)
                    }
                }
                "previewPrePrayerVoice" -> {
                    val prayerKey = call.argument<String>("prayerKey") ?: "dhuhr"
                    val prayerName = call.argument<String>("prayerName") ?: "الظهر"
                    FajrPreAlertPlayer.previewSpokenAlert(this, prayerKey, prayerName)
                    result.success(true)
                }
                "previewFajrPreAlert" -> {
                    val soundPath = call.argument<String>("soundPath")
                    val fallbackRaw = call.argument<String>("fallbackRaw") ?: "fagr"
                    FajrPreAlertPlayer.previewFajrAlert(this, soundPath, fallbackRaw)
                    result.success(true)
                }
                "stopPrePrayerPreview" -> {
                    FajrPreAlertPlayer.stop()
                    result.success(true)
                }
                "cancelAllPrayerAlarms" -> {
                    try {
                        PrayerAlarmReceiver.cancelAll(this)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("PRAYER_ALARM_ERROR", e.message, null)
                    }
                }
                "stopPrayerAudio" -> {
                    try {
                        PrayerAudioService.stopPlayback(this)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("PRAYER_AUDIO_ERROR", e.message, null)
                    }
                }
                "testPrayerAudio" -> {
                    try {
                        val isPreAlert = call.argument<Boolean>("isPreAlert") ?: false
                        val soundPath = call.argument<String>("soundPath")
                        val fallbackRaw = call.argument<String>("fallbackRaw")
                            ?: if (isPreAlert) "quran_bismillah" else "azan"
                        val soundMode = call.argument<String>("soundMode") ?: "audio"
                        val ringOnSilent = call.argument<Boolean>("ringOnSilent") ?: true
                        val flipToSilence = call.argument<Boolean>("flipToSilence") ?: true

                        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                        prefs.edit()
                            .putBoolean("adhan_ring_on_silent", ringOnSilent)
                            .putBoolean("adhan_flip_to_silence", flipToSilence)
                            .apply()

                        val prayerKey = call.argument<String>("prayerKey")
                            ?: if (isPreAlert) "pre_test" else "azan_test"
                        val prayerName = call.argument<String>("prayerName") ?: "تجربة"

                        val serviceIntent = Intent(this, PrayerAudioService::class.java).apply {
                            action = PrayerAudioService.ACTION_PLAY_PRAYER_AUDIO
                            putExtra(PrayerAudioService.EXTRA_PRAYER_KEY, prayerKey)
                            putExtra(PrayerAudioService.EXTRA_PRAYER_NAME, prayerName)
                            putExtra(PrayerAudioService.EXTRA_IS_PRE_ALERT, isPreAlert)
                            putExtra(PrayerAudioService.EXTRA_PRE_MINUTES, 15)
                            putExtra(PrayerAudioService.EXTRA_SOUND_PATH, soundPath ?: "")
                            putExtra(PrayerAudioService.EXTRA_FALLBACK_RAW, fallbackRaw)
                            putExtra(PrayerAudioService.EXTRA_SOUND_MODE, soundMode)
                            putExtra(PrayerAudioService.EXTRA_IS_TEST, true)
                        }
                        ContextCompat.startForegroundService(this, serviceIntent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("TEST_PRAYER_AUDIO_ERROR", e.message, null)
                    }
                }
                "pickCustomAudioFile" -> {
                    try {
                        val slot = call.argument<String>("slot") ?: "azan"
                        if (pendingAudioPickResult != null) {
                            pendingAudioPickResult?.success(null)
                            pendingAudioPickResult = null
                        }
                        pendingAudioPickSlot = slot
                        pendingAudioPickResult = result

                        val openDocIntent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "audio/*"
                            putExtra(
                                Intent.EXTRA_MIME_TYPES,
                                arrayOf("audio/*", "application/ogg")
                            )
                        }
                        val getContentIntent = Intent(Intent.ACTION_GET_CONTENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "audio/*"
                        }

                        val chosenIntent = if (openDocIntent.resolveActivity(packageManager) != null) {
                            openDocIntent
                        } else {
                            Intent.createChooser(getContentIntent, "اختر ملف الصوت")
                        }
                        startActivityForResult(chosenIntent, 9002)
                    } catch (e: Exception) {
                        pendingAudioPickResult = null
                        result.error("PICK_ERROR", e.message, null)
                    }
                }
                "requestUsageStats" -> {
                    try {
                        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                        intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "requestOverlay" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            )
                            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            startActivity(intent)
                            result.success(true)
                        } else {
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        try {
                            val intent = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION)
                            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            startActivity(intent)
                            result.success(true)
                        } catch (e2: Exception) {
                            result.error("ERROR", e2.message, null)
                        }
                    }
                }
                "requestBatteryOptimization" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                            intent.data = Uri.parse("package:$packageName")
                            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            startActivity(intent)
                            result.success(true)
                        } else {
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        try {
                            val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            startActivity(intent)
                            result.success(true)
                        } catch (e2: Exception) {
                            result.error("ERROR", e2.message, null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun hasUsageStatsPermission(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return false
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                packageName
            )
        } else {
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun hasOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun isIgnoringBatteryOptimizations(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
            pm?.isIgnoringBatteryOptimizations(packageName) ?: false
        } else {
            true
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == 9001 && resultCode == RESULT_OK) {
            val prefs = getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
            val dns = prefs.getString("dns_provider", "cloudflare_family") ?: "cloudflare_family"
            val keywords = prefs.getStringSet("blocked_keywords", emptySet())?.toList() ?: emptyList()
            val blackholes = prefs.getStringSet("blackhole_apps", emptySet())?.toList() ?: emptyList()
            com.wird.app.wird_app.protection.WerdVpnService.start(this, dns, keywords, blackholes)
        } else if (requestCode == 9002) {
            val pending = pendingAudioPickResult
            val slot = pendingAudioPickSlot
            pendingAudioPickResult = null
            if (pending == null) return

            if (resultCode != RESULT_OK || data?.data == null) {
                pending.success(null)
                return
            }

            val uri = data.data!!
            kotlin.concurrent.thread {
                try {
                    val displayName = resolveAudioDisplayName(uri)
                    val dir = File(filesDir, "prayer_sounds")
                    if (!dir.exists()) dir.mkdirs()
                    val outFile = File(dir, "custom_${slot}.audio")
                    contentResolver.openInputStream(uri)?.use { input ->
                        FileOutputStream(outFile).use { output ->
                            input.copyTo(output)
                        }
                    }
                    runOnUiThread {
                        if (outFile.exists() && outFile.length() > 0) {
                            pending.success(mapOf("path" to outFile.absolutePath, "name" to displayName))
                        } else {
                            pending.success(null)
                        }
                    }
                } catch (e: Exception) {
                    runOnUiThread {
                        pending.error("COPY_AUDIO_ERROR", e.message, null)
                    }
                }
            }
        }
    }

    private fun resolveAudioDisplayName(uri: Uri): String {
        var name: String? = null
        try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (idx >= 0) name = cursor.getString(idx)
                }
            }
        } catch (_: Exception) {}
        return name ?: uri.lastPathSegment ?: "صوت مخصص"
    }
}
