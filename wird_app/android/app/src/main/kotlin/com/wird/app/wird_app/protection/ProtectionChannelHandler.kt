package com.wird.app.wird_app.protection

import android.Manifest
import android.app.Activity
import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.net.VpnService
import android.os.Build
import android.provider.Settings
import android.util.Base64
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.concurrent.thread

class ProtectionChannelHandler(
    private val activity: Activity,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "com.wird.app/protection")

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkPermissions" -> {
                val perms = mapOf(
                    "vpnPrepared" to (VpnService.prepare(activity) == null),
                    "accessibility" to isAccessibilityServiceEnabled(),
                    "usageStats" to hasUsageStatsPermission(),
                    "overlay" to hasOverlayPermission(),
                    "microphone" to (ContextCompat.checkSelfPermission(
                        activity,
                        Manifest.permission.RECORD_AUDIO
                    ) == PackageManager.PERMISSION_GRANTED),
                    "isVpnRunning" to WerdVpnService.isVpnRunning,
                    "isAppGuardRunning" to WerdAccessibilityService.isServiceRunning
                )
                result.success(perms)
            }

            "requestVpnPermission" -> {
                val prepareIntent = VpnService.prepare(activity)
                if (prepareIntent != null) {
                    activity.startActivityForResult(prepareIntent, 9001)
                    result.success(false)
                } else {
                    result.success(true)
                }
            }

            "requestMicrophonePermission" -> {
                if (ContextCompat.checkSelfPermission(
                        activity,
                        Manifest.permission.RECORD_AUDIO
                    ) == PackageManager.PERMISSION_GRANTED
                ) {
                    result.success(true)
                } else {
                    androidx.core.app.ActivityCompat.requestPermissions(
                        activity,
                        arrayOf(Manifest.permission.RECORD_AUDIO),
                        1002
                    )
                    result.success(false)
                }
            }

            "startVpnService" -> {
                val dns = call.argument<String>("dnsProvider") ?: "cloudflare_family"
                val keywords = call.argument<List<String>>("blockedKeywords") ?: emptyList()
                val domains = call.argument<List<String>>("blockedDomains") ?: emptyList()
                val blackholes = call.argument<List<String>>("blackholeApps") ?: emptyList()

                // Save to native prefs
                val prefs = activity.getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
                val editor = prefs.edit()
                    .putString("dns_provider", dns)
                    .putStringSet("blocked_keywords", keywords.toSet())
                    .putStringSet("blocked_domains", domains.toSet())
                    .putStringSet("blackhole_apps", blackholes.toSet())
                editor.apply()

                if (keywords.isNotEmpty()) {
                    ProtectionKeywordMatcher.setCustomKeywords(keywords)
                }
                if (domains.isNotEmpty()) {
                    ProtectionKeywordMatcher.setCustomDomains(domains)
                }

                val prepareIntent = VpnService.prepare(activity)
                if (prepareIntent != null) {
                    // Need user approval from system VPN dialog
                    activity.startActivityForResult(prepareIntent, 9001)
                    result.success(false)
                    return
                }

                WerdVpnService.start(activity, dns, keywords, blackholes)
                result.success(true)
            }

            "stopVpnService" -> {
                WerdVpnService.stop(activity)
                result.success(true)
            }

            "isVpnRunning" -> {
                result.success(WerdVpnService.isVpnRunning)
            }

            "startAppGuard" -> {
                val pkgs = call.argument<List<String>>("blockedPackages") ?: emptyList()
                val rawTemptation = call.argument<List<String>>("temptationPackages") ?: emptyList()
                val keywords = call.argument<List<String>>("blockedKeywords") ?: emptyList()
                val domains = call.argument<List<String>>("blockedDomains") ?: emptyList()

                val temptationPkgs = rawTemptation.toMutableSet()
                if (temptationPkgs.contains("com.twitter.android")) {
                    temptationPkgs.add("com.twitter.android.lite")
                }

                WerdAccessibilityService.updateBlockedPackages(pkgs)
                WerdAccessibilityService.updateTemptationPackages(temptationPkgs)
                WerdAccessibilityService.updateBlockedKeywords(keywords)
                WerdAccessibilityService.updateBlockedDomains(domains)
                ProtectionKeywordMatcher.setCustomKeywords(keywords)
                ProtectionKeywordMatcher.setCustomDomains(domains)

                // Also save to native prefs so it survives service restarts
                val prefs = activity.getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
                prefs.edit()
                    .putStringSet("blocked_packages", pkgs.toSet())
                    .putStringSet("temptation_packages", temptationPkgs)
                    .putStringSet("blocked_keywords", keywords.toSet())
                    .putStringSet("blocked_domains", domains.toSet())
                    .apply()

                // Also sync temptation packages to native prefs for SocialMediaGuardService
                val nativePrefs = activity.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                nativePrefs.edit().putStringSet("temptation_packages", temptationPkgs).apply()

                result.success(true)
            }

            "syncProtectionConfig" -> {
                try {
                    val pkgs = call.argument<List<String>>("blockedPackages") ?: emptyList()
                    val rawTemptation = call.argument<List<String>>("temptationPackages") ?: emptyList()
                    val keywords = call.argument<List<String>>("blockedKeywords") ?: emptyList()
                    val domains = call.argument<List<String>>("blockedDomains") ?: emptyList()

                    val temptationPkgs = rawTemptation.toMutableSet()
                    if (temptationPkgs.contains("com.twitter.android")) {
                        temptationPkgs.add("com.twitter.android.lite")
                    }

                    WerdAccessibilityService.updateBlockedPackages(pkgs)
                    WerdAccessibilityService.updateTemptationPackages(temptationPkgs)
                    WerdAccessibilityService.updateBlockedKeywords(keywords)
                    WerdAccessibilityService.updateBlockedDomains(domains)
                    ProtectionKeywordMatcher.setCustomKeywords(keywords)
                    ProtectionKeywordMatcher.setCustomDomains(domains)

                    val prefs = activity.getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
                    prefs.edit()
                        .putStringSet("blocked_packages", pkgs.toSet())
                        .putStringSet("temptation_packages", temptationPkgs)
                        .putStringSet("blocked_keywords", keywords.toSet())
                        .putStringSet("blocked_domains", domains.toSet())
                        .apply()

                    val nativePrefs = activity.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                    nativePrefs.edit()
                        .putStringSet("temptation_packages", temptationPkgs)
                        .putStringSet("custom_social_packages", pkgs.toSet())
                        .apply()

                    result.success(true)
                } catch (e: Exception) {
                    result.error("SYNC_ERROR", e.message, null)
                }
            }

            "stopAppGuard" -> {
                WerdAccessibilityService.updateBlockedPackages(emptyList())
                val prefs = activity.getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
                prefs.edit().remove("blocked_packages").apply()
                result.success(true)
            }

            "isAppGuardRunning" -> {
                result.success(WerdAccessibilityService.isServiceRunning)
            }

            "getInstalledApps" -> {
                thread {
                    try {
                        val apps = getInstalledLaunchableApps()
                        activity.runOnUiThread {
                            result.success(apps)
                        }
                    } catch (e: Exception) {
                        activity.runOnUiThread {
                            result.error("APPS_ERROR", e.message, null)
                        }
                    }
                }
            }

            "triggerTestReminder" -> {
                SpiritualInterruptionActivity.launch(activity, "اختبار الحماية الذكية")
                result.success(true)
            }

            "openAccessibilitySettings" -> {
                try {
                    val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    activity.startActivity(intent)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("ERROR", e.message, null)
                }
            }

            "openOverlaySettings" -> {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:${activity.packageName}")
                        ).apply { flags = Intent.FLAG_ACTIVITY_NEW_TASK }
                        activity.startActivity(intent)
                    }
                    result.success(true)
                } catch (e: Exception) {
                    result.error("ERROR", e.message, null)
                }
            }

            "openUsageStatsSettings" -> {
                try {
                    val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    activity.startActivity(intent)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("ERROR", e.message, null)
                }
            }

            else -> result.notImplemented()
        }
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val expected = "${activity.packageName}/${WerdAccessibilityService::class.java.canonicalName}"
        val enabledServices = Settings.Secure.getString(
            activity.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false

        return enabledServices.contains(expected) ||
                enabledServices.contains(WerdAccessibilityService::class.java.simpleName)
    }

    private fun hasUsageStatsPermission(): Boolean {
        val appOps = activity.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return false
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                activity.packageName
            )
        } else {
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                activity.packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun hasOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(activity)
        } else {
            true
        }
    }

    private fun getInstalledLaunchableApps(): List<Map<String, String>> {
        val pm = activity.packageManager
        val intent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolveInfos = pm.queryIntentActivities(intent, 0)
        val result = mutableListOf<Map<String, String>>()

        val knownSocials = setOf(
            "com.instagram.android",
            "com.twitter.android",
            "com.facebook.katana",
            "com.zhiliaoapp.musically",
            "com.ss.android.ugc.trill",
            "com.reddit.frontpage",
            "org.telegram.messenger",
            "com.snapchat.android",
            "com.pinterest",
            "com.google.android.youtube"
        )

        val knownBrowsers = setOf(
            "com.android.chrome",
            "org.mozilla.firefox",
            "com.sec.android.app.sbrowser",
            "com.microsoft.emmx",
            "com.brave.browser",
            "com.opera.browser"
        )

        for (info in resolveInfos) {
            val pkg = info.activityInfo.packageName
            if (pkg == activity.packageName) continue // Exclude Werd itself

            val appName = info.loadLabel(pm).toString()
            val drawable = info.loadIcon(pm)
            val iconBase64 = drawableToBase64(drawable)

            val category = when {
                knownSocials.contains(pkg) -> "social"
                knownBrowsers.contains(pkg) -> "browser"
                else -> "other"
            }

            result.add(
                mapOf(
                    "packageName" to pkg,
                    "appName" to appName,
                    "category" to category,
                    "iconBase64" to iconBase64
                )
            )
        }

        return result
    }

    private fun drawableToBase64(drawable: Drawable): String {
        return try {
            val bitmap = if (drawable is BitmapDrawable && drawable.bitmap != null) {
                drawable.bitmap
            } else {
                val width = if (drawable.intrinsicWidth > 0) drawable.intrinsicWidth.coerceAtMost(96) else 64
                val height = if (drawable.intrinsicHeight > 0) drawable.intrinsicHeight.coerceAtMost(96) else 64
                val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(bmp)
                drawable.setBounds(0, 0, canvas.width, canvas.height)
                drawable.draw(canvas)
                bmp
            }
            val stream = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 80, stream)
            Base64.encodeToString(stream.toByteArray(), Base64.NO_WRAP)
        } catch (e: Exception) {
            ""
        }
    }
}
