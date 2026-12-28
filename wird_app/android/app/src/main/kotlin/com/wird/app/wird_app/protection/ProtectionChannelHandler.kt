package com.wird.app.wird_app.protection

import android.Manifest
import android.app.Activity
import android.app.AppOpsManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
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

    companion object {
        const val REQ_CODE_RECORD_AUDIO = 1002
        private const val ICON_TARGET_SIZE_PX = 36
        private const val MAX_ICON_BASE64_LENGTH = 8 * 1024

        @Volatile
        private var pendingMicPermissionResult: MethodChannel.Result? = null

        fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray): Boolean {
            if (requestCode != REQ_CODE_RECORD_AUDIO) return false
            val pending = pendingMicPermissionResult
            pendingMicPermissionResult = null
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pending?.success(granted)
            return true
        }
    }

    private val channel = MethodChannel(messenger, "com.wird.app/protection")

    init {
        channel.setMethodCallHandler(this)
    }

    fun onDetach() {
        channel.setMethodCallHandler(null)
        pendingMicPermissionResult?.success(false)
        pendingMicPermissionResult = null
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
                    pendingMicPermissionResult?.success(false)
                    pendingMicPermissionResult = result
                    androidx.core.app.ActivityCompat.requestPermissions(
                        activity,
                        arrayOf(Manifest.permission.RECORD_AUDIO),
                        REQ_CODE_RECORD_AUDIO
                    )
                }
            }

            "startVpnService" -> {
                val dns = call.argument<String>("dnsProvider") ?: "cloudflare_family"
                val keywords = call.argument<List<String>>("blockedKeywords") ?: emptyList()
                val domains = call.argument<List<String>>("blockedDomains") ?: emptyList()
                val blackholes = call.argument<List<String>>("blackholeApps") ?: emptyList()

                // Save to native prefs so VPN config survives reboots and restarts
                val prefs = activity.getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
                prefs.edit()
                    .putBoolean("vpn_enabled", true)
                    .putString("dns_provider", dns)
                    .putStringSet("blocked_keywords", keywords.toSet())
                    .putStringSet("blocked_domains", domains.toSet())
                    .putStringSet("blackhole_apps", blackholes.toSet())
                    .apply()

                ProtectionKeywordMatcher.setCustomKeywords(keywords)
                ProtectionKeywordMatcher.setCustomDomains(domains)

                val prepareIntent = VpnService.prepare(activity)
                if (prepareIntent != null) {
                    activity.startActivityForResult(prepareIntent, 9001)
                    result.success(false)
                    return
                }

                WerdVpnService.start(activity, dns, keywords, blackholes)
                result.success(true)
            }

            "stopVpnService" -> {
                val prefs = activity.getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
                prefs.edit().putBoolean("vpn_enabled", false).apply()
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

                WerdAccessibilityService.isGuardEnabled = true
                WerdAccessibilityService.updateBlockedPackages(pkgs)
                WerdAccessibilityService.updateTemptationPackages(temptationPkgs)
                WerdAccessibilityService.updateBlockedKeywords(keywords)
                WerdAccessibilityService.updateBlockedDomains(domains)
                ProtectionKeywordMatcher.setCustomKeywords(keywords)
                ProtectionKeywordMatcher.setCustomDomains(domains)

                val prefs = activity.getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
                prefs.edit()
                    .putBoolean("guard_enabled", true)
                    .putStringSet("blocked_packages", pkgs.toSet())
                    .putStringSet("temptation_packages", temptationPkgs)
                    .putStringSet("blocked_keywords", keywords.toSet())
                    .putStringSet("blocked_domains", domains.toSet())
                    .apply()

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

                    WerdAccessibilityService.isGuardEnabled = true
                    WerdAccessibilityService.updateBlockedPackages(pkgs)
                    WerdAccessibilityService.updateTemptationPackages(temptationPkgs)
                    WerdAccessibilityService.updateBlockedKeywords(keywords)
                    WerdAccessibilityService.updateBlockedDomains(domains)
                    ProtectionKeywordMatcher.setCustomKeywords(keywords)
                    ProtectionKeywordMatcher.setCustomDomains(domains)

                    val prefs = activity.getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
                    prefs.edit()
                        .putBoolean("guard_enabled", true)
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
                WerdAccessibilityService.isGuardEnabled = false
                WerdAccessibilityService.updateBlockedPackages(emptyList())
                WerdAccessibilityService.updateTemptationPackages(emptyList())
                ProtectionKeywordMatcher.setCustomKeywords(emptyList())
                ProtectionKeywordMatcher.setCustomDomains(emptyList())

                val prefs = activity.getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
                prefs.edit()
                    .putBoolean("guard_enabled", false)
                    .remove("blocked_packages")
                    .remove("temptation_packages")
                    .remove("blocked_keywords")
                    .remove("blocked_domains")
                    .apply()

                val nativePrefs = activity.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                nativePrefs.edit()
                    .remove("temptation_packages")
                    .remove("custom_social_packages")
                    .apply()

                result.success(true)
            }

            "isAppGuardRunning" -> {
                result.success(WerdAccessibilityService.isServiceRunning)
            }

            "getInstalledApps" -> {
                thread(name = "WirdInstalledAppsLoader") {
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
        val targetComponent = ComponentName(activity, WerdAccessibilityService::class.java)
        val enabledServices = Settings.Secure.getString(
            activity.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false

        return enabledServices
            .split(':')
            .asSequence()
            .mapNotNull { ComponentName.unflattenFromString(it.trim()) }
            .any { it == targetComponent }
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
            @Suppress("DEPRECATION")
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
        val seenPackages = HashSet<String>()

        val knownSocials = SocialPackagesCatalog.SOCIAL_PACKAGES + "org.telegram.messenger"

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
            if (pkg == activity.packageName || !seenPackages.add(pkg)) continue

            val appName = info.loadLabel(pm).toString()
            val drawable = runCatching { info.loadIcon(pm) }.getOrNull()
            val iconBase64 = if (drawable != null) drawableToBase64(drawable) else ""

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
        var scaled: Bitmap? = null
        return try {
            scaled = Bitmap.createBitmap(
                ICON_TARGET_SIZE_PX,
                ICON_TARGET_SIZE_PX,
                Bitmap.Config.ARGB_8888
            )
            val canvas = Canvas(scaled)
            drawable.setBounds(0, 0, ICON_TARGET_SIZE_PX, ICON_TARGET_SIZE_PX)
            drawable.draw(canvas)
            val stream = ByteArrayOutputStream()
            val format = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                Bitmap.CompressFormat.WEBP_LOSSY
            } else {
                @Suppress("DEPRECATION")
                Bitmap.CompressFormat.WEBP
            }
            scaled.compress(format, 65, stream)
            val encoded = Base64.encodeToString(stream.toByteArray(), Base64.NO_WRAP)
            if (encoded.length <= MAX_ICON_BASE64_LENGTH) encoded else ""
        } catch (_: Exception) {
            ""
        } finally {
            runCatching { scaled?.recycle() }
        }
    }
}
