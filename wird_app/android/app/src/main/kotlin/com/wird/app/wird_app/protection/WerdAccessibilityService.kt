package com.wird.app.wird_app.protection

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import java.util.Locale
import java.util.concurrent.CopyOnWriteArraySet
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class WerdAccessibilityService : AccessibilityService() {

    companion object {
        @Volatile
        var isServiceRunning = false
            private set

        @Volatile
        var isGuardEnabled = true

        private val blockedPackages = CopyOnWriteArraySet<String>()
        private val temptationPackages = CopyOnWriteArraySet<String>()
        @Volatile
        private var lastInterceptedPackage: String? = null
        @Volatile
        private var lastInterceptTime: Long = 0L

        fun updateBlockedPackages(packages: Collection<String>) {
            blockedPackages.clear()
            blockedPackages.addAll(packages)
        }

        fun updateTemptationPackages(packages: Collection<String>) {
            temptationPackages.clear()
            temptationPackages.addAll(packages)
        }

        fun updateBlockedKeywords(keywords: Collection<String>) {
            ProtectionKeywordMatcher.setCustomKeywords(keywords)
        }

        fun updateBlockedDomains(domains: Collection<String>) {
            ProtectionKeywordMatcher.setCustomDomains(domains)
        }
    }

    private val socialPackages = SocialPackagesCatalog.SOCIAL_PACKAGES

    private val socialDomains = SocialPackagesCatalog.SOCIAL_DOMAINS

    private val supportedBrowsers = setOf(
        "com.android.chrome",
        "org.chromium.chrome",
        "com.sec.android.app.sbrowser",
        "com.microsoft.emmx",
        "org.mozilla.firefox",
        "com.brave.browser",
        "com.opera.browser",
        "com.opera.mini.native",
        "com.google.android.googlequicksearchbox",
        "com.duckduckgo.mobile.android",
        "com.huawei.browser",
        "com.mi.globalbrowser"
    )

    private val appStoreAndInstallers = setOf(
        "com.android.vending", // Google Play Store
        "com.google.android.packageinstaller",
        "com.android.packageinstaller",
        "com.samsung.android.packageinstaller"
    )

    private val systemSafePackages = setOf(
        "com.android.systemui",
        "com.android.settings",
        "com.google.android.dialer",
        "com.android.phone",
        "com.android.server.telecom",
        "com.samsung.android.dialer",
        "com.android.launcher",
        "com.sec.android.app.launcher",
        "com.google.android.apps.nexuslauncher",
        "com.miui.home",
        "com.huawei.android.launcher",
        "com.oppo.launcher"
    )

    private val mainHandler = Handler(Looper.getMainLooper())
    private var matcherExecutor: ExecutorService = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "WerdAccessibilityMatcher").apply { isDaemon = true }
    }

    @Volatile
    private var lastBrowserCheckTime: Long = 0L
    @Volatile
    private var lastAppStoreCheckTime: Long = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        isServiceRunning = true

        if (matcherExecutor.isShutdown) {
            matcherExecutor = Executors.newSingleThreadExecutor { runnable ->
                Thread(runnable, "WerdAccessibilityMatcher").apply { isDaemon = true }
            }
        }

        // Load saved protection state from SharedPreferences
        val prefs = getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
        isGuardEnabled = prefs.getBoolean("guard_enabled", true)

        val savedApps = prefs.getStringSet("blocked_packages", emptySet()) ?: emptySet()
        blockedPackages.clear()
        blockedPackages.addAll(savedApps)

        val savedTemptation = prefs.getStringSet("temptation_packages", emptySet()) ?: emptySet()
        temptationPackages.clear()
        temptationPackages.addAll(savedTemptation)

        val savedKeywords = prefs.getStringSet("blocked_keywords", null)
        if (!savedKeywords.isNullOrEmpty()) {
            ProtectionKeywordMatcher.setCustomKeywords(savedKeywords)
        }

        val savedDomains = prefs.getStringSet("blocked_domains", null)
        if (!savedDomains.isNullOrEmpty()) {
            ProtectionKeywordMatcher.setCustomDomains(savedDomains)
        }

        // Mutate existing serviceInfo so XML attributes (canRetrieveWindowContent, etc.) are preserved
        val info = serviceInfo ?: AccessibilityServiceInfo()
        info.eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
            AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED or
            AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
        info.feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
        info.flags = info.flags or AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS
        info.notificationTimeout = 150
        serviceInfo = info
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || !isGuardEnabled) return

        // CRITICAL PRIVACY GUARD: Never inspect password fields or password events
        if (event.isPassword) return

        val pkgName = event.packageName?.toString() ?: return
        if (pkgName == packageName) return // Ignore Werd itself
        if (systemSafePackages.contains(pkgName)) return // Ignore system core UI

        // 1. Instant Temptation / Adult Trigger App Blocking (24/7 Hard Interception)
        val isTemptationApp = temptationPackages.contains(pkgName) ||
            (temptationPackages.contains("com.twitter.android") && (pkgName == "com.twitter.android.lite" || pkgName.contains("twitter")))
        if (isTemptationApp) {
            val now = System.currentTimeMillis()
            if (pkgName != lastInterceptedPackage || (now - lastInterceptTime) > 3000L) {
                lastInterceptedPackage = pkgName
                lastInterceptTime = now

                performGlobalAction(GLOBAL_ACTION_HOME)
                SpiritualInterruptionActivity.launch(
                    this,
                    "تطبيق ضمن قائمة الحماية والتصفح الآمن 🛡️ ($pkgName)",
                    SpiritualInterruptionActivity.MODE_TEMPTATION
                )
                recordBlockMetric("temptation_block_count")
            }
            return
        }

        // 2. Instant App Blocking (User-Selected Blocked Apps)
        if (blockedPackages.contains(pkgName)) {
            val now = System.currentTimeMillis()
            if (pkgName != lastInterceptedPackage || (now - lastInterceptTime) > 600L) {
                lastInterceptedPackage = pkgName
                lastInterceptTime = now

                performGlobalAction(GLOBAL_ACTION_HOME)
                SpiritualInterruptionActivity.launch(
                    this,
                    pkgName,
                    SpiritualInterruptionActivity.MODE_TEMPTATION
                )
                recordBlockMetric("app_block_count")
            }
            return
        }

        // 3. Social Media Blocking during Prayer Times and Wird Times (0ms latency)
        val nativePrefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
        val customSocial = nativePrefs.getStringSet("custom_social_packages", emptySet<String>()) ?: emptySet<String>()
        val isMonitoredSocial = socialPackages.contains(pkgName) || customSocial.contains(pkgName)

        if (isMonitoredSocial) {
            val blockDuringPrayer = nativePrefs.getBoolean("block_social_during_prayer", true)
            val prayerCheck = checkIsPrayerTimeNow(nativePrefs)

            if (prayerCheck.first && blockDuringPrayer) {
                val now = System.currentTimeMillis()
                if (pkgName != lastInterceptedPackage || (now - lastInterceptTime) > 600L) {
                    lastInterceptedPackage = pkgName
                    lastInterceptTime = now

                    performGlobalAction(GLOBAL_ACTION_HOME)
                    val prayerName = prayerCheck.second ?: "الصلاة المفروضة"
                    SpiritualInterruptionActivity.launch(
                        this,
                        "موعد: $prayerName 🕌 (السوشيال ميديا محظورة وقت الصلاة)",
                        SpiritualInterruptionActivity.MODE_PRAYER
                    )
                    recordBlockMetric("prayer_social_block_count")
                }
                return
            }

            val blockDuringWird = nativePrefs.getBoolean("block_social_during_wird", true)
            val wirdCheck = checkIsWirdTimeNow(nativePrefs)

            if (wirdCheck.first && blockDuringWird) {
                val now = System.currentTimeMillis()
                if (pkgName != lastInterceptedPackage || (now - lastInterceptTime) > 600L) {
                    lastInterceptedPackage = pkgName
                    lastInterceptTime = now

                    performGlobalAction(GLOBAL_ACTION_HOME)
                    val wirdTitle = wirdCheck.second ?: "الورد اليومي"
                    val wirdType = wirdCheck.third ?: "quran"
                    val targetMode = if (wirdType == "sleep" || wirdTitle.contains("نوم") || wirdTitle.contains("النوم")) {
                        SpiritualInterruptionActivity.MODE_SLEEP
                    } else {
                        SpiritualInterruptionActivity.MODE_QURAN
                    }
                    SpiritualInterruptionActivity.launch(
                        this,
                        "موعد: $wirdTitle",
                        targetMode
                    )
                    recordBlockMetric("wird_social_block_count")
                }
                return
            }
        }

        // 4. App Store & Package Installer Interception (Prevent Inappropriate Installs)
        if (appStoreAndInstallers.contains(pkgName)) {
            handleAppStoreEvent(event)
            return
        }

        // 5. Browser Search Bar & Navigation Interception
        if (supportedBrowsers.contains(pkgName)) {
            handleBrowserEvent(event)
            return
        }

        // 6. In-App UI Content Inspection STRICTLY restricted to monitored social packages
        // NEVER scrape arbitrary third-party apps (banking, auth, messaging, healthcare, etc.)
        if (isMonitoredSocial && event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            handleInAppContentEvent(event, pkgName)
        }
    }

    private fun handleAppStoreEvent(event: AccessibilityEvent) {
        val now = System.currentTimeMillis()
        if (now - lastAppStoreCheckTime < 200L) return
        lastAppStoreCheckTime = now

        val texts = mutableListOf<String>()
        event.text?.forEach { cs ->
            val s = cs.toString().trim()
            if (s.length >= 3 && !ProtectionKeywordMatcher.isPlaceholder(s)) {
                texts.add(s)
            }
        }

        val rootNode = rootInActiveWindow
        if (rootNode != null) {
            try {
                collectStoreTexts(rootNode, texts, 0)
            } finally {
                recycleSafe(rootNode)
            }
        }

        if (texts.isEmpty()) return
        val snapshot = texts.toList()
        submitMatcherTask {
            for (text in snapshot) {
                val (isMatch, matchedTerm) = ProtectionKeywordMatcher.matches(text)
                if (isMatch) {
                    mainHandler.post {
                        val triggerNow = System.currentTimeMillis()
                        if ((triggerNow - lastInterceptTime) > 2500L) {
                            lastInterceptTime = triggerNow
                            performGlobalAction(GLOBAL_ACTION_HOME)
                            SpiritualInterruptionActivity.launch(
                                this,
                                "تم منع تثبيت وتصفح محتوى غير لائق 🛡️ ($matchedTerm)",
                                SpiritualInterruptionActivity.MODE_TEMPTATION
                            )
                            recordBlockMetric("store_install_prevented_count")
                        }
                    }
                    return@submitMatcherTask
                }
            }
        }
    }

    private fun recycleSafe(node: AccessibilityNodeInfo?) {
        if (node != null && Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            runCatching {
                @Suppress("DEPRECATION")
                node.recycle()
            }
        }
    }

    private fun collectStoreTexts(node: AccessibilityNodeInfo?, results: MutableList<String>, depth: Int) {
        if (node == null || depth > 16 || results.size >= 50 || node.isPassword) return

        val text = node.text?.toString() ?: node.contentDescription?.toString()
        if (!text.isNullOrBlank() && text.length >= 3 && !ProtectionKeywordMatcher.isPlaceholder(text)) {
            results.add(text)
        }

        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            try {
                collectStoreTexts(child, results, depth + 1)
            } finally {
                recycleSafe(child)
            }
        }
    }

    private fun handleInAppContentEvent(event: AccessibilityEvent, pkgName: String) {
        val texts = mutableListOf<String>()
        event.text?.forEach { cs ->
            val s = cs.toString().trim()
            if (s.length >= 3 && !ProtectionKeywordMatcher.isPlaceholder(s)) {
                texts.add(s)
            }
        }

        val root = rootInActiveWindow
        if (root != null) {
            try {
                collectInAppTexts(root, texts, 0)
            } finally {
                recycleSafe(root)
            }
        }

        if (texts.isEmpty()) return
        val snapshot = texts.toList()
        submitMatcherTask {
            for (t in snapshot) {
                val (match, term) = ProtectionKeywordMatcher.matches(t)
                if (match) {
                    // Only interrupt the session; NEVER silently add to a permanent auto-blocklist
                    mainHandler.post {
                        val triggerNow = System.currentTimeMillis()
                        if ((triggerNow - lastInterceptTime) > 2500L) {
                            lastInterceptTime = triggerNow
                            performGlobalAction(GLOBAL_ACTION_HOME)
                            val label = try {
                                val appInfo = packageManager.getApplicationInfo(pkgName, 0)
                                packageManager.getApplicationLabel(appInfo).toString()
                            } catch (_: Exception) {
                                pkgName
                            }
                            SpiritualInterruptionActivity.launch(
                                this,
                                "محتوى غير لائق تم حجبه 🛡️ ($label: $term)",
                                SpiritualInterruptionActivity.MODE_TEMPTATION
                            )
                            recordBlockMetric("adult_app_block_count")
                        }
                    }
                    return@submitMatcherTask
                }
            }
        }
    }

    private fun collectInAppTexts(node: AccessibilityNodeInfo?, results: MutableList<String>, depth: Int) {
        if (node == null || depth > 12 || results.size >= 40 || node.isPassword) return

        val text = node.text?.toString() ?: node.contentDescription?.toString()
        if (!text.isNullOrBlank() && text.length >= 3 && !ProtectionKeywordMatcher.isPlaceholder(text)) {
            results.add(text)
        }

        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            try {
                collectInAppTexts(child, results, depth + 1)
            } finally {
                recycleSafe(child)
            }
        }
    }

    private fun handleBrowserEvent(event: AccessibilityEvent) {
        val now = System.currentTimeMillis()
        val eventType = event.eventType

        // Throttle rapid in-page content change events to at most once per 150ms
        if (eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED) {
            if (now - lastBrowserCheckTime < 150L) return
        }
        lastBrowserCheckTime = now

        val rootNode = rootInActiveWindow
        val relevantTexts = try {
            extractRelevantTexts(event, rootNode)
        } finally {
            recycleSafe(rootNode)
        }

        if (relevantTexts.isEmpty()) return

        submitMatcherTask {
            for (text in relevantTexts) {
                if (ProtectionKeywordMatcher.isPlaceholder(text)) continue
                val (isMatch, matchedTerm) = ProtectionKeywordMatcher.matches(text)
                if (isMatch) {
                    val reason = if (matchedTerm != null && (matchedTerm.contains(".") || matchedTerm.startsWith("http"))) {
                        "زيارة موقع محظور: $matchedTerm"
                    } else {
                        "البحث عن: $matchedTerm"
                    }
                    mainHandler.post { triggerInterruption(reason) }
                    return@submitMatcherTask
                }

                // Block social media websites inside browsers during Prayer or Wird windows
                // Match host boundary strictly so "x.com" NEVER false-blocks dropbox.com / fedex.com / fox.com
                val extractedHost = runCatching {
                    val trimmed = text.trim()
                    val candidate = if (trimmed.contains("://")) trimmed else "https://$trimmed"
                    android.net.Uri.parse(candidate).host?.lowercase(Locale.ROOT)?.removePrefix("www.")
                }.getOrNull() ?: ""
                val matchedSocialDomain = if (extractedHost.isNotEmpty() && extractedHost.contains('.')) {
                    socialDomains.firstOrNull { domain ->
                        extractedHost == domain || extractedHost.endsWith(".$domain")
                    }
                } else {
                    null
                }
                if (matchedSocialDomain != null) {
                    val nativePrefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                    val blockDuringPrayer = nativePrefs.getBoolean("block_social_during_prayer", true)
                    val prayerCheck = checkIsPrayerTimeNow(nativePrefs)
                    if (prayerCheck.first && blockDuringPrayer) {
                        val prayerName = prayerCheck.second ?: "الصلاة المفروضة"
                        mainHandler.post {
                            val triggerNow = System.currentTimeMillis()
                            if ((triggerNow - lastInterceptTime) > 600L) {
                                lastInterceptTime = triggerNow
                                performGlobalAction(GLOBAL_ACTION_BACK)
                                SpiritualInterruptionActivity.launch(
                                    this,
                                    "موعد: $prayerName 🕌 (تصفح السوشيال ميديا محظور وقت الصلاة)",
                                    SpiritualInterruptionActivity.MODE_PRAYER
                                )
                                recordBlockMetric("prayer_social_block_count")
                            }
                        }
                        return@submitMatcherTask
                    }

                    val blockDuringWird = nativePrefs.getBoolean("block_social_during_wird", true)
                    val wirdCheck = checkIsWirdTimeNow(nativePrefs)
                    if (wirdCheck.first && blockDuringWird) {
                        val wirdTitle = wirdCheck.second ?: "الورد اليومي"
                        val wirdType = wirdCheck.third ?: "quran"
                        val targetMode = if (wirdType == "sleep" || wirdTitle.contains("نوم") || wirdTitle.contains("النوم")) {
                            SpiritualInterruptionActivity.MODE_SLEEP
                        } else {
                            SpiritualInterruptionActivity.MODE_QURAN
                        }
                        mainHandler.post {
                            val triggerNow = System.currentTimeMillis()
                            if ((triggerNow - lastInterceptTime) > 600L) {
                                lastInterceptTime = triggerNow
                                performGlobalAction(GLOBAL_ACTION_BACK)
                                SpiritualInterruptionActivity.launch(
                                    this,
                                    "موعد: $wirdTitle",
                                    targetMode
                                )
                                recordBlockMetric("wird_social_block_count")
                            }
                        }
                        return@submitMatcherTask
                    }
                }
            }
        }
    }

    private fun submitMatcherTask(task: () -> Unit) {
        if (matcherExecutor.isShutdown) return
        runCatching {
            matcherExecutor.execute {
                runCatching(task)
            }
        }
    }

    /**
     * Extracts full texts from the active input view, currently focused input field,
     * address/search bars, and page titles.
     */
    private fun extractRelevantTexts(event: AccessibilityEvent, root: AccessibilityNodeInfo?): List<String> {
        val results = mutableListOf<String>()

        // 1. Source node text (if it's an editable non-password input being typed into, or URL bar)
        runCatching {
            event.source?.let { src ->
                try {
                    if (!src.isPassword && (src.isEditable || isAddressOrSearchNode(src))) {
                        src.text?.toString()?.takeIf { it.isNotBlank() }?.let { results.add(it) }
                    }
                } finally {
                    recycleSafe(src)
                }
            }
        }

        // 2. Currently focused input field in active window (omnibox or web page input, never passwords)
        if (root != null) {
            runCatching {
                root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)?.let { focused ->
                    try {
                        if (!focused.isPassword) {
                            focused.text?.toString()?.takeIf { it.isNotBlank() }?.let { results.add(it) }
                        }
                    } finally {
                        recycleSafe(focused)
                    }
                }
            }

            // 3. Search bars and URL bars ONLY (NOT the entire web page WebView!)
            collectUrlAndSearchTexts(root, results, 0)
        }

        // 4. Also check event text if it's text changed event in an input (already guarded by event.isPassword above)
        if (event.eventType == AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED) {
            event.text?.forEach { cs ->
                val s = cs.toString().trim()
                if (s.length >= 3 && !ProtectionKeywordMatcher.isPlaceholder(s)) {
                    results.add(s)
                }
            }
        }

        return results
    }

    private fun isAddressOrSearchNode(node: AccessibilityNodeInfo): Boolean {
        val resId = node.viewIdResourceName?.lowercase(Locale.ROOT) ?: ""

        val isSearchBarId = resId.contains("url_bar") ||
            resId.contains("location_bar") ||
            resId.contains("search_box") ||
            resId.contains("omnibox") ||
            resId.contains("address_bar") ||
            resId.contains("url_field") ||
            resId.contains("toolbar_edit_text")

        // Never scrape arbitrary web page EditText inputs (emails, chats, OTP forms);
        // restrict editable matching strictly to known search/url/query resource IDs.
        val isExplicitSearchInput = node.isEditable && (
            resId.contains("search") ||
                resId.contains("url") ||
                resId.contains("query")
            )

        return isSearchBarId || isExplicitSearchInput
    }

    private fun collectUrlAndSearchTexts(node: AccessibilityNodeInfo?, results: MutableList<String>, depth: Int) {
        if (node == null || depth > 15 || node.isPassword) return

        if (isAddressOrSearchNode(node)) {
            val text = node.text?.toString()
            if (!text.isNullOrBlank() && !ProtectionKeywordMatcher.isPlaceholder(text)) {
                results.add(text)
            }
        }

        val resId = node.viewIdResourceName?.lowercase(Locale.ROOT) ?: ""
        if (resId.endsWith(":id/title") || resId.contains("page_title") || resId.contains("tab_title")) {
            val titleText = node.text?.toString() ?: node.contentDescription?.toString()
            if (!titleText.isNullOrBlank() && !ProtectionKeywordMatcher.isPlaceholder(titleText)) {
                results.add(titleText)
            }
        }

        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            try {
                collectUrlAndSearchTexts(child, results, depth + 1)
            } finally {
                recycleSafe(child)
            }
        }
    }

    private fun triggerInterruption(reason: String) {
        val now = System.currentTimeMillis()
        if ((now - lastInterceptTime) > 2500L) {
            lastInterceptTime = now
            performGlobalAction(GLOBAL_ACTION_BACK)
            SpiritualInterruptionActivity.launch(this, reason, SpiritualInterruptionActivity.MODE_TEMPTATION)
            recordBlockMetric("web_block_count")
        }
    }

    private fun checkIsPrayerTimeNow(prefs: android.content.SharedPreferences): Pair<Boolean, String?> {
        var jsonString = prefs.getString("prayer_windows_json", null)
        if (jsonString.isNullOrEmpty() || jsonString == "[]") {
            runCatching {
                val flutterPrefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                jsonString = flutterPrefs.getString("flutter.cached_prayer_windows_json", null)
            }
        }
        if (jsonString.isNullOrEmpty() || jsonString == "[]") return Pair(false, null)

        val calendar = java.util.Calendar.getInstance()
        val nowMinuteOfDay = calendar.get(java.util.Calendar.HOUR_OF_DAY) * 60 + calendar.get(java.util.Calendar.MINUTE)

        try {
            val array = org.json.JSONArray(jsonString)
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val hour = obj.optInt("hour", -1)
                val minute = obj.optInt("minute", -1)
                val duration = obj.optInt("durationMinutes", 30)
                val name = obj.optString("name", "الصلاة المفروضة")

                if (hour in 0..23 && minute in 0..59) {
                    val startMinute = hour * 60 + minute
                    val endMinute = startMinute + duration

                    val isMatch = if (endMinute >= 1440) {
                        val wrapEnd = endMinute % 1440
                        nowMinuteOfDay >= (startMinute - 2) || nowMinuteOfDay <= wrapEnd
                    } else if (startMinute - 2 < 0) {
                        nowMinuteOfDay >= (1440 + startMinute - 2) || nowMinuteOfDay <= endMinute
                    } else {
                        nowMinuteOfDay in (startMinute - 2)..endMinute
                    }

                    if (isMatch) {
                        return Pair(true, name)
                    }
                }
            }
        } catch (_: Exception) {}
        return Pair(false, null)
    }

    private fun checkIsWirdTimeNow(prefs: android.content.SharedPreferences): Triple<Boolean, String?, String?> {
        val jsonString = prefs.getString("wird_windows_json", null) ?: return Triple(false, null, null)
        val calendar = java.util.Calendar.getInstance()
        val nowMinuteOfDay = calendar.get(java.util.Calendar.HOUR_OF_DAY) * 60 + calendar.get(java.util.Calendar.MINUTE)
        val todayStr = java.text.SimpleDateFormat("yyyy-MM-dd", Locale.US).format(java.util.Date())

        try {
            val array = org.json.JSONArray(jsonString)
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val isCompleted = obj.optBoolean("isCompletedToday", false)
                if (isCompleted) continue

                val type = obj.optString("type", "quran")
                val blockSocialMedia = obj.optBoolean("blockSocialMedia", type == "sleep")
                if (!blockSocialMedia) continue

                if (type == "sleep") {
                    val sleepGuardMode = obj.optString("sleepGuardMode", "auto_block")
                    if (sleepGuardMode == "notify_then_block") {
                        val confirmedDate = prefs.getString("sleep_block_confirmed_date", "") ?: ""
                        if (confirmedDate != todayStr) continue
                    }
                }

                val hour = obj.optInt("hour", -1)
                val minute = obj.optInt("minute", -1)
                val duration = obj.optInt("durationMinutes", 45)
                val title = obj.optString("title", "الورد اليومي")

                if (hour in 0..23 && minute in 0..59) {
                    val startMinute = hour * 60 + minute
                    val endMinute = startMinute + duration

                    val isMatch = if (endMinute >= 1440) {
                        val wrapEnd = endMinute % 1440
                        nowMinuteOfDay >= (startMinute - 5) || nowMinuteOfDay <= wrapEnd
                    } else if (startMinute - 5 < 0) {
                        nowMinuteOfDay >= (1440 + startMinute - 5) || nowMinuteOfDay <= endMinute
                    } else {
                        nowMinuteOfDay in (startMinute - 5)..endMinute
                    }

                    if (isMatch) {
                        return Triple(true, title, type)
                    }
                }
            }
        } catch (_: Exception) {}
        return Triple(false, null, null)
    }

    private fun recordBlockMetric(key: String) {
        runCatching {
            val prefs = getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
            val count = prefs.getInt(key, 0) + 1
            prefs.edit().putInt(key, count).apply()
        }
    }

    override fun onInterrupt() {}

    override fun onDestroy() {
        isServiceRunning = false
        mainHandler.removeCallbacksAndMessages(null)
        runCatching { matcherExecutor.shutdownNow() }
        super.onDestroy()
    }
}
