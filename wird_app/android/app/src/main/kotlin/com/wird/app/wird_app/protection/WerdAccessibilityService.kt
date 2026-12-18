package com.wird.app.wird_app.protection

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import java.util.Locale

class WerdAccessibilityService : AccessibilityService() {

    companion object {
        var isServiceRunning = false
            private set

        private val blockedPackages = mutableSetOf<String>()
        private val temptationPackages = mutableSetOf<String>()
        private var lastInterceptedPackage: String? = null
        private var lastInterceptTime: Long = 0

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

    private val socialPackages = setOf(
        "com.instagram.android",
        "com.instagram.lite",
        "com.facebook.katana",
        "com.facebook.orca",
        "com.facebook.lite",
        "com.facebook.mlite",
        "com.zhiliaoapp.musically",
        "com.ss.android.ugc.trill",
        "com.zhiliao.musically",
        "com.google.android.youtube",
        "com.google.android.apps.youtube.music",
        "com.twitter.android",
        "com.twitter.android.lite",
        "com.snapchat.android",
        "com.reddit.frontpage",
        "com.pinterest",
        "com.instagram.barcelona", // Threads
        "com.netflix.mediaclient",
        "tv.twitch.android.app",
        "com.kwai.video"
    )

    private val socialDomains = listOf(
        "facebook.com", "fb.com", "m.facebook.com",
        "instagram.com", "tiktok.com",
        "youtube.com", "m.youtube.com", "youtu.be",
        "twitter.com", "x.com",
        "snapchat.com", "reddit.com", "threads.net",
        "netflix.com", "twitch.tv"
    )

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

    private var lastBrowserCheckTime: Long = 0
    private var lastAppStoreCheckTime: Long = 0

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

    private val communicationPackages = setOf(
        "com.whatsapp",
        "com.whatsapp.w4b",
        "org.telegram.messenger",
        "com.google.android.apps.messaging",
        "com.android.mms",
        "com.google.android.gm"
    )

    private val verifiedSafePackages = mutableSetOf<String>()
    private val autoBlockedAdultPackages = mutableSetOf<String>()

    private fun isAdultApp(pkgName: String): Pair<Boolean, String?> {
        if (autoBlockedAdultPackages.contains(pkgName)) return Pair(true, pkgName)
        if (verifiedSafePackages.contains(pkgName) || systemSafePackages.contains(pkgName)) return Pair(false, null)

        // 1. Check package name string directly
        val (pkgMatch, pkgTerm) = ProtectionKeywordMatcher.matchesText(pkgName.replace('.', ' ').replace('_', ' '))
        if (pkgMatch) {
            autoBlockedAdultPackages.add(pkgName)
            return Pair(true, pkgTerm)
        }

        // 2. Check app display name / label from PackageManager
        try {
            val appInfo = packageManager.getApplicationInfo(pkgName, 0)
            val label = packageManager.getApplicationLabel(appInfo).toString()
            val (labelMatch, labelTerm) = ProtectionKeywordMatcher.matches(label)
            if (labelMatch) {
                autoBlockedAdultPackages.add(pkgName)
                return Pair(true, label)
            }
        } catch (e: Exception) {}

        verifiedSafePackages.add(pkgName)
        return Pair(false, null)
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        isServiceRunning = true

        // Load initially saved blocked apps from shared preferences
        val prefs = getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
        val savedApps = prefs.getStringSet("blocked_packages", emptySet()) ?: emptySet()
        blockedPackages.addAll(savedApps)

        // Load initially saved temptation apps
        val savedTemptation = prefs.getStringSet("temptation_packages", emptySet()) ?: emptySet()
        temptationPackages.addAll(savedTemptation)

        // Load initially saved keywords
        val savedKeywords = prefs.getStringSet("blocked_keywords", null)
        if (savedKeywords != null && savedKeywords.isNotEmpty()) {
            ProtectionKeywordMatcher.setCustomKeywords(savedKeywords)
        }

        // Load initially saved domains
        val savedDomains = prefs.getStringSet("blocked_domains", null)
        if (savedDomains != null && savedDomains.isNotEmpty()) {
            ProtectionKeywordMatcher.setCustomDomains(savedDomains)
        }

        // Configure accessibility event listening
        // Listens to WINDOW_STATE_CHANGED (app switch / page nav), VIEW_TEXT_CHANGED (keystrokes in input),
        // and WINDOW_CONTENT_CHANGED (live web page search / AJAX updates in Google)
        serviceInfo = AccessibilityServiceInfo().apply {
            eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                    AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED or
                    AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            flags = AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS
            notificationTimeout = 50
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return

        val pkgName = event.packageName?.toString() ?: return
        if (pkgName == packageName) return // Ignore Werd itself
        if (systemSafePackages.contains(pkgName)) return // Ignore system core UI

        // 0. Auto-block Apps with Inappropriate Name or Package (0ms check)
        val (isAdult, adultTerm) = isAdultApp(pkgName)
        if (isAdult) {
            val now = System.currentTimeMillis()
            if (pkgName != lastInterceptedPackage || (now - lastInterceptTime) > 3000) {
                lastInterceptedPackage = pkgName
                lastInterceptTime = now

                performGlobalAction(GLOBAL_ACTION_HOME)
                val label = try {
                    val appInfo = packageManager.getApplicationInfo(pkgName, 0)
                    packageManager.getApplicationLabel(appInfo).toString()
                } catch (e: Exception) {
                    pkgName
                }
                SpiritualInterruptionActivity.launch(
                    this,
                    "تطبيق غير لائق تم حظره تلقائياً لحمايتك 🛡️ ($label)",
                    SpiritualInterruptionActivity.MODE_TEMPTATION
                )
                recordBlockMetric("adult_app_block_count")
            }
            return
        }

        // 1. Instant Temptation / Adult Trigger App Blocking (24/7 Hard Interception)
        val isTemptationApp = temptationPackages.contains(pkgName) ||
                (temptationPackages.contains("com.twitter.android") && (pkgName == "com.twitter.android.lite" || pkgName.contains("twitter")))
        if (isTemptationApp) {
            val now = System.currentTimeMillis()
            if (pkgName != lastInterceptedPackage || (now - lastInterceptTime) > 3000) {
                lastInterceptedPackage = pkgName
                lastInterceptTime = now

                performGlobalAction(GLOBAL_ACTION_HOME)
                SpiritualInterruptionActivity.launch(
                    this,
                    "تطبيق مصنف كباب فتنة ومحتوى مخل 🛡️ ($pkgName)",
                    SpiritualInterruptionActivity.MODE_TEMPTATION
                )
                recordBlockMetric("temptation_block_count")
            }
            return
        }

        // 2. Instant App Blocking (General Blocked Apps)
        if (blockedPackages.contains(pkgName)) {
            val now = System.currentTimeMillis()
            if (pkgName != lastInterceptedPackage || (now - lastInterceptTime) > 600) {
                lastInterceptedPackage = pkgName
                lastInterceptTime = now

                // Immediately return user to home screen to close blocked app
                performGlobalAction(GLOBAL_ACTION_HOME)

                // Launch Spiritual Interruption screen
                SpiritualInterruptionActivity.launch(
                    this,
                    pkgName,
                    SpiritualInterruptionActivity.MODE_TEMPTATION
                )

                // Record block event in native prefs
                recordBlockMetric("app_block_count")
            }
            return
        }

        // 3. Social Media Blocking during Prayer Times and Wird Times (0ms latency)
        val nativePrefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
        val customSocial = nativePrefs.getStringSet("custom_social_packages", emptySet<String>()) ?: emptySet<String>()
        if (socialPackages.contains(pkgName) || customSocial.contains(pkgName)) {
            val blockDuringPrayer = nativePrefs.getBoolean("block_social_during_prayer", true)
            val prayerCheck = checkIsPrayerTimeNow(nativePrefs)

            if (prayerCheck.first && blockDuringPrayer) {
                val now = System.currentTimeMillis()
                if (pkgName != lastInterceptedPackage || (now - lastInterceptTime) > 600) {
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
                if (pkgName != lastInterceptedPackage || (now - lastInterceptTime) > 600) {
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

        // 6. In-App UI Content Inspection for other third-party apps on window state changes
        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED && !communicationPackages.contains(pkgName)) {
            handleInAppContentEvent(event, pkgName)
        }
    }

    private fun handleAppStoreEvent(event: AccessibilityEvent) {
        val now = System.currentTimeMillis()
        if (now - lastAppStoreCheckTime < 200) return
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
            collectStoreTexts(rootNode, texts, 0)
        }

        for (text in texts) {
            val (isMatch, matchedTerm) = ProtectionKeywordMatcher.matches(text)
            if (isMatch) {
                performGlobalAction(GLOBAL_ACTION_HOME)
                SpiritualInterruptionActivity.launch(
                    this,
                    "تم منع تثبيت وتصفح محتوى غير لائق 🛡️ ($matchedTerm)",
                    SpiritualInterruptionActivity.MODE_TEMPTATION
                )
                recordBlockMetric("store_install_prevented_count")
                return
            }
        }
    }

    private fun collectStoreTexts(node: AccessibilityNodeInfo?, results: MutableList<String>, depth: Int) {
        if (node == null || depth > 16 || results.size >= 50) return

        val text = node.text?.toString() ?: node.contentDescription?.toString()
        if (!text.isNullOrBlank() && text.length >= 3 && !ProtectionKeywordMatcher.isPlaceholder(text)) {
            results.add(text)
        }

        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            collectStoreTexts(child, results, depth + 1)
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
            collectInAppTexts(root, texts, 0)
        }

        for (t in texts) {
            val (match, term) = ProtectionKeywordMatcher.matches(t)
            if (match) {
                autoBlockedAdultPackages.add(pkgName)
                performGlobalAction(GLOBAL_ACTION_HOME)
                val label = try {
                    val appInfo = packageManager.getApplicationInfo(pkgName, 0)
                    packageManager.getApplicationLabel(appInfo).toString()
                } catch (e: Exception) {
                    pkgName
                }
                SpiritualInterruptionActivity.launch(
                    this,
                    "تطبيق يحتوي على محتوى غير لائق تم حظره 🛡️ ($label: $term)",
                    SpiritualInterruptionActivity.MODE_TEMPTATION
                )
                recordBlockMetric("adult_app_block_count")
                return
            }
        }
    }

    private fun collectInAppTexts(node: AccessibilityNodeInfo?, results: MutableList<String>, depth: Int) {
        if (node == null || depth > 12 || results.size >= 40) return

        val text = node.text?.toString() ?: node.contentDescription?.toString()
        if (!text.isNullOrBlank() && text.length >= 3 && !ProtectionKeywordMatcher.isPlaceholder(text)) {
            results.add(text)
        }

        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            collectInAppTexts(child, results, depth + 1)
        }
    }

    private fun handleBrowserEvent(event: AccessibilityEvent) {
        val now = System.currentTimeMillis()
        val eventType = event.eventType

        // Throttle rapid in-page content change events (e.g. cursor blink / animations) to at most once per 150ms
        if (eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED) {
            if (now - lastBrowserCheckTime < 150) return
        }
        lastBrowserCheckTime = now

        val rootNode = rootInActiveWindow
        val relevantTexts = extractRelevantTexts(event, rootNode)

        for (text in relevantTexts) {
            if (ProtectionKeywordMatcher.isPlaceholder(text)) continue
            val (isMatch, matchedTerm) = ProtectionKeywordMatcher.matches(text)
            if (isMatch) {
                val reason = if (matchedTerm != null && (matchedTerm.contains(".") || matchedTerm.startsWith("http"))) {
                    "زيارة موقع محظور: $matchedTerm"
                } else {
                    "البحث عن: $matchedTerm"
                }
                triggerInterruption(reason)
                return
            }

            // Block social media websites inside browsers during Prayer or Wird windows
            val lower = text.lowercase(Locale.ROOT)
            val matchedSocialDomain = socialDomains.firstOrNull { lower.contains(it) }
            if (matchedSocialDomain != null) {
                val nativePrefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                val blockDuringPrayer = nativePrefs.getBoolean("block_social_during_prayer", true)
                val prayerCheck = checkIsPrayerTimeNow(nativePrefs)
                if (prayerCheck.first && blockDuringPrayer) {
                    if ((now - lastInterceptTime) > 600) {
                        lastInterceptTime = now
                        performGlobalAction(GLOBAL_ACTION_BACK)
                        val prayerName = prayerCheck.second ?: "الصلاة المفروضة"
                        SpiritualInterruptionActivity.launch(
                            this,
                            "موعد: $prayerName 🕌 (تصفح السوشيال ميديا محظور وقت الصلاة)",
                            SpiritualInterruptionActivity.MODE_PRAYER
                        )
                        recordBlockMetric("prayer_social_block_count")
                    }
                    return
                }

                val blockDuringWird = nativePrefs.getBoolean("block_social_during_wird", true)
                val wirdCheck = checkIsWirdTimeNow(nativePrefs)
                if (wirdCheck.first && blockDuringWird) {
                    if ((now - lastInterceptTime) > 600) {
                        lastInterceptTime = now
                        performGlobalAction(GLOBAL_ACTION_BACK)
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
        }
    }

    /**
     * Extracts full texts from the active input view, currently focused input field,
     * address/search bars, and page titles.
     * Guarantees real-time detection as soon as a complete word/phrase is typed,
     * without scanning background web views or new tab shortcuts.
     */
    private fun extractRelevantTexts(event: AccessibilityEvent, root: AccessibilityNodeInfo?): List<String> {
        val results = mutableListOf<String>()

        // 1. Source node text (if it's an editable input being typed into, or URL bar)
        try {
            event.source?.let { src ->
                if (src.isEditable || isAddressOrSearchNode(src)) {
                    src.text?.toString()?.takeIf { it.isNotBlank() }?.let { results.add(it) }
                }
            }
        } catch (e: Exception) {}

        // 2. Currently focused input field in active window (omnibox or web page input)
        if (root != null) {
            try {
                root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)?.let { focused ->
                    focused.text?.toString()?.takeIf { it.isNotBlank() }?.let { results.add(it) }
                }
            } catch (e: Exception) {}

            // 3. Search bars and URL bars ONLY (NOT the entire web page WebView!)
            collectUrlAndSearchTexts(root, results, 0)
        }

        // 4. Also check event text if it's text changed event in an input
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
        val className = node.className?.toString() ?: ""

        val isSearchBarId = resId.contains("url_bar") ||
                resId.contains("location_bar") ||
                resId.contains("search_box") ||
                resId.contains("omnibox") ||
                resId.contains("address_bar") ||
                resId.contains("url_field") ||
                resId.contains("toolbar_edit_text")

        val isEditableInput = node.isEditable && (
                className.contains("EditText") ||
                        resId.contains("search") ||
                        resId.contains("url") ||
                        resId.contains("query")
                )

        return isSearchBarId || isEditableInput
    }

    /**
     * Recursively traverses and extracts text ONLY from search bars, URL bars, and active tab titles.
     * Prevents scanning general background layout nodes, ad widgets, or shortcut tiles.
     */
    private fun collectUrlAndSearchTexts(node: AccessibilityNodeInfo?, results: MutableList<String>, depth: Int) {
        if (node == null || depth > 15) return

        if (isAddressOrSearchNode(node)) {
            val text = node.text?.toString()
            if (!text.isNullOrBlank() && !ProtectionKeywordMatcher.isPlaceholder(text)) {
                results.add(text)
            }
        }

        // Only check top-level active tab/page title bar (not background grid tiles)
        val resId = node.viewIdResourceName?.lowercase(Locale.ROOT) ?: ""
        if (resId.endsWith(":id/title") || resId.contains("page_title") || resId.contains("tab_title")) {
            val titleText = node.text?.toString() ?: node.contentDescription?.toString()
            if (!titleText.isNullOrBlank() && !ProtectionKeywordMatcher.isPlaceholder(titleText)) {
                results.add(titleText)
            }
        }

        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            collectUrlAndSearchTexts(child, results, depth + 1)
        }
    }

    private fun triggerInterruption(reason: String) {
        val now = System.currentTimeMillis()
        if ((now - lastInterceptTime) > 2500) {
            lastInterceptTime = now

            // Force back to abort navigation
            performGlobalAction(GLOBAL_ACTION_BACK)

            // Launch Spiritual Interruption screen with Sheikh Yasser Al-Dossari
            SpiritualInterruptionActivity.launch(this, reason, SpiritualInterruptionActivity.MODE_TEMPTATION)

            // Record web block metric
            recordBlockMetric("web_block_count")
        }
    }

    private fun checkIsPrayerTimeNow(prefs: android.content.SharedPreferences): Pair<Boolean, String?> {
        var jsonString = prefs.getString("prayer_windows_json", null)
        if (jsonString.isNullOrEmpty() || jsonString == "[]") {
            try {
                val flutterPrefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                jsonString = flutterPrefs.getString("flutter.cached_prayer_windows_json", null)
            } catch (_: Exception) {}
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
        } catch (e: Exception) {}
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
        } catch (e: Exception) {}
        return Triple(false, null, null)
    }

    private fun recordBlockMetric(key: String) {
        try {
            val prefs = getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
            val count = prefs.getInt(key, 0) + 1
            prefs.edit().putInt(key, count).apply()
        } catch (e: Exception) {}
    }

    override fun onInterrupt() {
        // Accessibility service interrupted
    }

    override fun onDestroy() {
        isServiceRunning = false
        super.onDestroy()
    }
}
