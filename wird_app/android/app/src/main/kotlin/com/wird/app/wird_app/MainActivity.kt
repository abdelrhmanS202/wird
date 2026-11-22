package com.wird.app.wird_app

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.wird.app.wird_app.protection.ProtectionChannelHandler

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.wird.app/system_permissions"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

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
                        WirdAlarmReceiver.scheduleAlarm(this, seconds, rawName)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ALARM_ERROR", e.message, null)
                    }
                }
                "stopAlarm" -> {
                    WirdAlarmReceiver.stopAlarm()
                    result.success(true)
                }
                "updateSocialGuardConfig" -> {
                    try {
                        val blockDuringWird = call.argument<Boolean>("blockDuringWird") ?: true
                        val blockDuringPrayer = call.argument<Boolean>("blockDuringPrayer") ?: true
                        val reminderIntervalMinutes = (call.argument<Int>("reminderIntervalMinutes") ?: 15).coerceIn(1, 40)
                        val wirdWindows = call.argument<List<Map<String, Any>>>("wirdWindows") ?: emptyList()
                        val prayerWindows = call.argument<List<Map<String, Any>>>("prayerWindows") ?: emptyList()

                        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                        val editor = prefs.edit()
                        editor.putBoolean("block_social_during_wird", blockDuringWird)
                        editor.putBoolean("block_social_during_prayer", blockDuringPrayer)
                        editor.putInt("social_reminder_interval_minutes", reminderIntervalMinutes)

                        val wirdJsonArray = org.json.JSONArray()
                        for (item in wirdWindows) {
                            wirdJsonArray.put(org.json.JSONObject(item))
                        }
                        editor.putString("wird_windows_json", wirdJsonArray.toString())

                        val prayerJsonArray = org.json.JSONArray()
                        for (item in prayerWindows) {
                            prayerJsonArray.put(org.json.JSONObject(item))
                        }
                        editor.putString("prayer_windows_json", prayerJsonArray.toString())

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
                        r?.play()
                        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({ r?.stop() }, 3000)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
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
        }
    }
}
