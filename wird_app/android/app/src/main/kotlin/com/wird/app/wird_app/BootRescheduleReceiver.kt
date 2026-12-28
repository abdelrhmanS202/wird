package com.wird.app.wird_app

import android.app.AlarmManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.VpnService
import com.wird.app.wird_app.protection.ProtectionKeywordMatcher
import com.wird.app.wird_app.protection.WerdVpnService

/**
 * Unified system event receiver that restores persisted alarms and user-enabled
 * background services after device reboot, app update, time/timezone change,
 * or exact-alarm permission changes.
 */
class BootRescheduleReceiver : BroadcastReceiver() {

    companion object {
        private val ALLOWED_ACTIONS = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON",
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED
        )
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (!ALLOWED_ACTIONS.contains(action)) return

        // 1. Reschedule persisted Prayer Adhan & pre-prayer alarms
        runCatching {
            PrayerAlarmReceiver.reschedulePersistedAlarms(context)
        }

        // 2. Reschedule persisted Wird audio alarms
        runCatching {
            WirdAlarmReceiver.reschedulePersistedAlarms(context)
        }

        // 3. Reschedule persisted Sleep Wird reminder
        runCatching {
            SleepWirdAlarmReceiver.reschedulePersistedReminder(context)
        }

        // 4. Restart SocialMediaGuardService if the user had enabled it
        runCatching {
            val nativePrefs = context.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
            if (nativePrefs.getBoolean("social_guard_enabled", false)) {
                SocialMediaGuardService.startService(context)
            }
        }

        // 5. Restart WerdVpnService if the user had enabled it and system VPN consent is still granted
        runCatching {
            val protectionPrefs = context.getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
            val vpnEnabled = protectionPrefs.getBoolean("vpn_enabled", false)
            if (vpnEnabled && VpnService.prepare(context) == null) {
                val dns = protectionPrefs.getString("dns_provider", "cloudflare_family") ?: "cloudflare_family"
                val keywords = protectionPrefs.getStringSet("blocked_keywords", emptySet())?.toList() ?: emptyList()
                val domains = protectionPrefs.getStringSet("blocked_domains", emptySet())?.toList() ?: emptyList()
                val blackholes = protectionPrefs.getStringSet("blackhole_apps", emptySet())?.toList() ?: emptyList()
                if (keywords.isNotEmpty()) ProtectionKeywordMatcher.setCustomKeywords(keywords)
                if (domains.isNotEmpty()) ProtectionKeywordMatcher.setCustomDomains(domains)
                WerdVpnService.start(context, dns, keywords, blackholes)
            }
        }
    }
}
