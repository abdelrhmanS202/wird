package com.wird.app.wird_app.protection

import android.net.Uri
import java.net.URLDecoder
import java.util.Locale
import java.util.concurrent.CopyOnWriteArraySet

/**
 * Intelligent Keyword & URL Matcher for Werd Clean Protection.
 *
 * Designed to eliminate false-positives:
 * 1. Matches single keywords (e.g. "xxx", "porn", "سكس", "sex") ONLY as discrete whole-word tokens.
 *    Single characters (like "/"), innocent words ("unisex", "sussex", "ميكانيكا", "section"),
 *    or age references ("عمر 18 سنة") will NEVER trigger a false positive.
 * 2. Matches multi-word phrases (e.g. "افلام اباحية", "افلام +18", "صور عارية") with Arabic
 *    diacritic and alef normalization.
 * 3. Handles "+18" and "18+" as distinct preserved rating tokens.
 * 4. Extracts and checks search engine query parameters (q=, query=, etc.) and adult domains.
 */
object ProtectionKeywordMatcher {

    // Pre-compiled Regex constants (zero per-call Regex allocations)
    private val REGEX_ARABIC_DIACRITICS = Regex("[\u064B-\u065F\u0670]")
    private val REGEX_ALEF = Regex("[أإآٱ]")
    private val REGEX_PLUS_18 = Regex("(?i)\\+\\s*18")
    private val REGEX_18_PLUS = Regex("(?i)18\\s*\\+")
    private val REGEX_TOKENS = Regex("(?i)\\+18|[\\p{L}\\p{Nd}]+")
    private val REGEX_NON_WORD_PLUS = Regex("[^\\p{L}\\p{Nd}+\\s]")
    private val REGEX_WHITESPACE = Regex("\\s+")

    private val customKeywords = CopyOnWriteArraySet<String>()
    private val customDomains = CopyOnWriteArraySet<String>()

    @Volatile
    private var normalizedCustomPhrases: List<Pair<String, String>> = emptyList()
    @Volatile
    private var normalizedCustomSingleWords: Map<String, String> = emptyMap()

    // Arabic and English multi-word adult phrases
    val DEFAULT_PHRASES = listOf(
        // Arabic Multi-word Phrases (مصر، الخليج، الإمارات، الشام، المغرب العربي)
        "افلام اباحية", "أفلام إباحية", "افلام اباحيه", "أفلام إباحيه",
        "فيلم اباحي", "فيلم إباحي", "افلام جنسية", "أفلام جنسية", "فيلم جنسي",
        "افلام +18", "أفلام +18", "افلام 18+", "أفلام 18+",
        "مقاطع +18", "مقاطع 18+", "فيديوهات +18", "فيديوهات 18+",
        "صور +18", "صور 18+", "محتوى +18", "محتوى 18+",
        "سكس +18", "سكس 18+",
        "مواقع اباحية", "مواقع إباحية", "مواقع اباحيه", "مواقع إباحيه",
        "موقع اباحي", "موقع إباحي", "مواقع جنسية", "موقع جنسي",
        "صور عارية", "صور عاريه", "صور عري", "صور ملط", "فيديو عاري",
        "مقاطع عارية", "فضيحة جنسية", "تسريب جنسي", "ممارسة الجنس",
        "رقص ساخن", "رقص عاري", "رقص منازل ساخن", "رقص منزلي ساخن",
        "رقص بلدي ساخن", "رقص شرقي ساخن", "رقص فاجر", "رقص غرف نوم", "رقص ملط",
        "رقص خليجي خاص", "رقص اماراتي ساخن", "رقص شيلات ساخن", "رقص مغربي ساخن",
        "شطيح ساخن", "شطيح مغربي ساخن", "رقص لايف ساخن", "رقص بنات ساخن",
        "سهرات خاصة", "سهرة خاصة", "سهرات بنات", "جلسات خاصة", "سهرات خليجية",
        "مقاطع سهرات", "سوالف كبار", "سوالف ليل", "بثوث ساخنة", "بثوث تانجو",
        "تانجو لايف ساخن", "تانغو مسرب", "مقاطع تانجو", "لايفات ساخنة", "بث مباشر ساخن",
        "استعراض بنات", "استعراض خاص", "استعراض ملط", "استعراض لحم",
        "مقاطع مسربة", "تسريبات مسربة", "فضايح بنات", "فضايح خليجيات", "فضايح تيك توك", "فضايح لايف",
        "بنات سناب ساخن", "بنات ملط", "مقاطع ملط",
        "سكس عربي", "سكس مترجم", "سكس محارم", "سكس خليجي", "سكس مصري", "سكس مغربي", "سكس عراقي",
        "سكس تونسي", "سكس جزائري", "سكس سوري", "سكس لبناني", "سكس سعودي", "سكس اماراتي", "سكس كويتي",
        "افلام سكس", "أفلام سكس", "مقاطع سكس", "فيديوهات سكس", "سكس بنات",
        "عرب نار", "سكس شغال",
        "أنمي للكبار", "انمي للكبار", "قصص جنسية", "شات جنسي", "تعارف جنسي",
        "كاميرات جنسية", "بث مباشر جنسي",
        "مقاطع مثيرة", "صور مثيرة", "مشاهد مثيرة", "فيديوهات مثيرة", "محتوى مثير", "رقص مثير", "لبس مثير",
        "نسوانجي ساخن", "نسوان بلدي",

        // مصطلحات وبحث الأطفال والمراهقين العفوي (حاجات عيب / قلة أدب / ملابس / تقبيل)
        "حاجات عيب", "حاجه عيب", "مقاطع عيب", "فيديوهات عيب", "صور عيب", "كلام عيب", "حاجات عيب للكبار",
        "قليل الادب", "قليل الأدب", "قليلة ادب", "قليلة الأدب", "قلة ادب", "قلة الأدب", "افلام قليلة ادب", "فيديوهات قليلة الادب", "مقاطع قليلة الادب", "كلام قليل ادب",
        "من غير هدوم", "بدون ملابس", "من غير ملابس", "بدون هدوم", "بنات بدون ملابس", "بنات من غير هدوم", "ستات من غير هدوم", "نساء بدون ملابس",
        "بدون اواعي", "من غير اواعي", "بنات مصلخات", "بنات قالعات", "قالعة ملط",
        "بوس ساخن", "بوس شفايف", "بوس ومص", "بوس مص", "بوس في الفم", "تقبيل شفايف", "قبلات ساخنة", "مشاهد بوس", "مقاطع بوس", "بوس احضان", "احضان ساخنة",
        "مشاهد ساخنة", "لقطات ساخنة", "مشاهد ممنوعة", "ممنوع من العرض", "للكبار فقط", "حاجات كبار", "حركات كبار", "افلام كبار", "مقاطع كبار",
        "فيديوهات وسخة", "مقاطع وسخة", "حاجات وسخة", "كلام وسخ",
        "في اوضة النوم", "في غرفة النوم", "فوق السرير ساخن", "على السرير ساخن",
        "ليلة الدخلة", "ليلة دخلة", "ليله الدخله", "دخلة بلدي", "فض غشاء",
        "اوضاع الجماع", "طريقة الجماع", "علاقة زوجية ساخنة",
        "سكس انمي", "سكس كرتون", "كرتون سكس",

        // ألعاب وتطبيقات غير لائقة بالأطفال ومحتوى مشبوه
        "تطبيقات +18", "تطبيق +18", "العاب للكبار", "ألعاب للكبار", "العاب +18", "ألعاب +18",
        "العاب جنسية", "ألعاب جنسية", "لعبة جنسية", "شات للكبار", "دردشة +18", "بنات لايف ساخن",
        "adult games", "sexy games", "hookup app", "adult dating", "strip poker",

        // تطبيقات البث المباشر المخلة ولايف البنات وشات الفيديو العشوائي
        "لايف بنات", "لايف بنات ساخن", "لايف بنات مثير", "بث بنات ساخن", "بث مباشر بنات", "بثوث بنات ساخنة",
        "شات فيديو بنات", "محادثات فيديو عشوائية", "فيديو شات عشوائي", "دردشة فيديو عشوائية", "دردشة فيديو 1v1", "فيديو شات 1v1",
        "كاميرات لايف ساخنة", "شات كاميرات ساخنة", "شات كاميرات مباشر", "غرف دردشة خاصة ساخنة", "غرف خاصة للكبار", "غرف دردشة للكبار",
        "تعارف بنات لايف", "تواصل مع جميلات", "بنات بالقرب منك لايف", "مكالمات فيديو خاصة للكبار", "مكالمة فيديو ساخنة", "مكالمات بنات ساخنة",
        "لايف مثير", "بثوث مثيرة", "استعراض لايف ساخن", "استعراض كاميرات", "رومات صوتية خاصة للكبار", "جلسات وناسة لايف", "سهرات لايف ساخنة",
        "بثوث تانجو ساخنة", "لايفات تانجو ساخنة", "تسريبات لايف تانجو", "مقاطع تانجو لايف", "لايف شات ساخن",
        "شات كبار صوت وصورة", "شات تعارف صوت وصورة", "رومات خاصة للكبار", "غرف كبار", "بنات كاميرات", "كاميرات بنات", "لايفات بنات",
        "شحن كوينز لايف", "هدايا لايف ساخنة", "شات تعارف كبار", "لايف استعراض بنات",
        "تيك توك 18+", "تيك توك بدون قيود", "تيك توك للكبار", "انستغرام بدون قيود", "تليجرام بدون قيود", "تليجرام للكبار",
        "فك حظر المكالمات للكبار", "مشاهدة البثوث بدون قيود", "غرف بدون قيود", "بث مباشر بدون حظر",

        // مراهنات وقمار وتطبيقات مشبوهة
        "1xbet", "1x bet", "betway", "melbet", "linebet", "bet365", "betwinner", "mostbet",
        "كازينو اونلاين", "مراهنات رياضية", "لعب قمار", "روليت كازينو", "ماكينات القمار", "صالة قمار",
        "بوكر اونلاين", "العاب قمار", "قمار اونلاين", "casino online", "sports betting", "slot machine",
        "online poker", "roulette casino",

        // قروض ربوية مشبوهة وتطبيقات استغلال
        "قروض سريعة", "سلفة سريعة", "قرض فوري بدون ضامن", "قروض شخصية فورية", "سلفة كاش فورية",
        "قروض اونلاين سريعة", "instant loan app", "payday loan app", "quick cash loan",

        // English Multi-word Phrases
        "adult video", "adult videos", "adult movie", "adult movies",
        "adult film", "adult films", "adult content", "adult site", "adult sites",
        "sex video", "sex videos", "sex movie", "sex movies", "sex tape",
        "hardcore porn", "free porn", "porn video", "porn videos", "porn movie", "porn movies",
        "xxx video", "xxx videos", "xxx movie", "xxx movies",
        "nude photos", "nude pics", "nude women", "naked girls", "naked women",
        "without clothes", "no clothes", "girls without clothes", "women without clothes",
        "hot sex", "live sex", "cam sex", "sex chat",
        "kissing hot", "hot kissing", "french kiss", "lip kiss", "kissing in bed",
        "boy and girl kissing", "kissing video", "bad videos hot", "dirty videos",
        "erotic dance", "strip dance", "striptease", "lap dance", "belly dance hot",
        "hot dance", "leaked tape", "onlyfans leak", "onlyfans leaks", "leaked nudes",
        "sensual massage", "adult cam", "live cam girls", "webcam sex", "dirty chat",
        "dirty talk", "explicit video", "nsfw video", "nsfw clips", "sex scandal",
        "live stream girls", "live girls hot", "hot live stream", "video chat girls", "random video chat",
        "1v1 video chat", "private video call adult", "private show cam", "cam girls live", "live cam show",
        "live chat adult", "stranger video chat", "meet girls live", "adult live stream", "uncensored live",
        "uncensored video", "uncensored chat", "no censorship live", "unlimited video calls adult",
        "random video chat with girls", "live video call with girls", "hot cam chat", "dirty cam",
        "adult webcam", "live cam girls hot", "flirt live chat", "hookup video chat",
        "tiktok 18+", "telegram 18+", "instagram 18+", "whatsapp 18+"
    )

    // Standalone single words / tokens (only matched as whole words, NEVER substring)
    val DEFAULT_SINGLE_WORDS = listOf(
        // Symbols / Ratings (exact standalone token)
        "+18", "18+",

        // Arabic Single Words (matched ONLY as standalone discrete word tokens)
        "اباحي", "إباحي", "اباحية", "إباحية", "اباحيه", "إباحيه",
        "سكس", "بورن", "نيك", "منيوك", "متناكة", "متناكه",
        "شرموطة", "شرموطه", "قحبة", "قحبه", "قحاب", "كحاب", "عاهرة", "عاهره", "دعارة", "دعاره",
        "طيز", "زب", "كس", "لواط", "سحاق", "هنتاي", "اتاشي", "نودز", "ديوث", "دياثه",
        "عريانة", "عريانه", "عريانين", "مشلحة", "مشلحه", "مصلخة", "مصلخه", "مفصخة", "مفصخه",
        "ملط", "نسوانجي",
        "1xbet", "كازينو", "مراهنات", "روليت", "قمار",

        // English Single Words / Brands (matched ONLY as standalone discrete word tokens)
        "porn", "porno", "pornography", "pornhub",
        "xxx", "xvideos", "xnxx", "xhamster", "redtube", "youporn",
        "brazzers", "spankbang", "hentai", "rule34", "onlyfans",
        "erotic", "erotica", "nsfw", "nude", "nudes", "naked",
        "sex", "milf", "blowjob", "handjob", "cumshot", "deepthroat",
        "threesome", "gangbang", "orgasm", "boobs", "pussy", "dildo",
        "striptease", "stripper",
        "casino", "gambling", "betting", "poker",
        "chamet", "poppo", "livu", "omegle", "ometv", "stripchat", "chaturbate", "bongacams"
    )

    // Known Major Adult Domains
    val BLOCKED_DOMAINS = setOf(
        "pornhub.com", "xvideos.com", "xnxx.com", "xhamster.com", "redtube.com",
        "youporn.com", "brazzers.com", "spankbang.com", "chaturbate.com", "stripchat.com",
        "bongacams.com", "onlyfans.com", "rule34.xxx", "nhentai.net", "beeg.com",
        "tube8.com", "eporner.com", "hqporner.com", "livejasmin.com", "cam4.com",
        "myfreecams.com", "arabx.cam", "arabysexy.com", "al-jenseya.com"
    )

    // Pre-normalized built-in phrases and single words initialized once
    private val normalizedDefaultPhrases: List<Pair<String, String>> by lazy {
        val seen = HashSet<String>()
        DEFAULT_PHRASES.mapNotNull { phrase ->
            val clean = cleanNormalizedPhrase(phrase)
            if (clean.isNotEmpty() && seen.add(clean)) clean to phrase else null
        }
    }

    private val normalizedDefaultSingleWords: Map<String, String> by lazy {
        val map = LinkedHashMap<String, String>()
        for (word in DEFAULT_SINGLE_WORDS) {
            val norm = normalize(word)
            if (norm.isNotEmpty() && !map.containsKey(norm)) {
                map[norm] = word
            }
        }
        map
    }

    fun setCustomKeywords(keywords: Collection<String>) {
        customKeywords.clear()
        val cleaned = keywords.map { it.trim() }.filter { it.isNotEmpty() }
        customKeywords.addAll(cleaned)

        val phrases = ArrayList<Pair<String, String>>()
        val singles = LinkedHashMap<String, String>()
        val seenPhrases = HashSet<String>()
        for (kw in cleaned) {
            if (kw.contains(" ")) {
                val clean = cleanNormalizedPhrase(kw)
                if (clean.isNotEmpty() && seenPhrases.add(clean)) {
                    phrases.add(clean to kw)
                }
            } else {
                val norm = normalize(kw)
                if (norm.isNotEmpty() && !singles.containsKey(norm)) {
                    singles[norm] = kw
                }
            }
        }
        normalizedCustomPhrases = phrases
        normalizedCustomSingleWords = singles
    }

    fun setCustomDomains(domains: Collection<String>) {
        customDomains.clear()
        for (d in domains) {
            val raw = d.trim().lowercase(Locale.ROOT)
                .removePrefix("https://")
                .removePrefix("http://")
                .removePrefix("www.")
            if (raw.isNotEmpty()) {
                val host = raw.substringBefore('/').substringBefore('?').substringBefore('#').substringBefore(':').trim()
                if (host.isNotEmpty()) {
                    customDomains.add(host)
                    // Automatically add all known mirror/alias domains for major platforms
                    if (host == "twitter.com" || host == "x.com" || host == "mobile.twitter.com" || host == "t.co") {
                        customDomains.add("twitter.com")
                        customDomains.add("x.com")
                        customDomains.add("mobile.twitter.com")
                        customDomains.add("t.co")
                    } else if (host == "reddit.com" || host == "redd.it") {
                        customDomains.add("reddit.com")
                        customDomains.add("redd.it")
                        customDomains.add("old.reddit.com")
                    } else if (host == "tiktok.com") {
                        customDomains.add("tiktok.com")
                        customDomains.add("vt.tiktok.com")
                    }
                }
                if (raw.contains('/') && raw != host) {
                    customDomains.add(raw.trimEnd('/'))
                }
            }
        }
    }

    val PLACEHOLDERS = setOf(
        "search or type web address",
        "search or type url",
        "search or type a web address",
        "search or type",
        "type a web address",
        "ابحث أو اكتب عنوان ويب",
        "ابحث أو اكتب عنوان url",
        "ابحث أو اكتب",
        "بحث أو كتابة عنوان ويب",
        "new tab",
        "تبويب جديد",
        "chrome",
        "google",
        "https://",
        "http://",
        "about:blank",
        "chrome://newtab",
        "chrome-native://newtab"
    )

    fun isPlaceholder(text: String): Boolean {
        val s = text.trim().lowercase(Locale.ROOT)
        return s.isEmpty() ||
                PLACEHOLDERS.contains(s) ||
                s.startsWith("chrome://") ||
                s.startsWith("chrome-native://") ||
                s.startsWith("about:")
    }

    /**
     * Strict and safe domain matching:
     * Matches ONLY exact domains or true subdomains (e.g. "mobile.twitter.com" for "twitter.com").
     * NEVER uses loose substring matching, which causes false-positives
     * (e.g. "xnxx.com" containing "x.com" or "stripchat.com" containing "t.co").
     */
    fun isDomainMatched(host: String, targetDomain: String): Boolean {
        val cleanHost = host.lowercase(Locale.ROOT).trim().removePrefix("www.")
        val cleanTarget = targetDomain.lowercase(Locale.ROOT).trim().removePrefix("www.")
        if (cleanHost.isEmpty() || cleanTarget.isEmpty()) return false

        // 1. Exact domain match
        if (cleanHost == cleanTarget) return true

        // 2. Subdomain match (e.g. "mobile.twitter.com" matches "twitter.com")
        if (cleanHost.endsWith(".$cleanTarget")) return true

        return false
    }

    /**
     * Normalizes text:
     * - Converts to lowercase
     * - Strips Arabic diacritics (tashkeel)
     * - Strips tatweel (kashida)
     * - Normalizes alef (أ, إ, آ, ٱ -> ا)
     * - Normalizes yaa (ى -> ي)
     * - Normalizes taa marbuta (ة -> ه)
     * - Standardizes +18 and 18+ variations
     */
    fun normalize(text: String): String {
        var s = text.lowercase(Locale.ROOT)
        // Strip Arabic diacritics
        s = REGEX_ARABIC_DIACRITICS.replace(s, "")
        // Strip tatweel
        s = s.replace("\u0640", "")
        // Normalize alef
        s = REGEX_ALEF.replace(s, "ا")
        // Normalize yaa
        s = s.replace("ى", "ي")
        // Normalize taa marbuta
        s = s.replace("ة", "ه")
        // Standardize +18 variations: "+ 18", "18 +", "18+" -> "+18"
        s = REGEX_PLUS_18.replace(s, "+18")
        s = REGEX_18_PLUS.replace(s, "+18")
        return s
    }

    private fun cleanNormalizedPhrase(text: String): String {
        val norm = normalize(text)
        return REGEX_WHITESPACE.replace(REGEX_NON_WORD_PLUS.replace(norm, " "), " ").trim()
    }

    /**
     * Extracts discrete word tokens.
     * Preserves "+18" as an atomic token.
     * Sequences of non-word symbols (like "/") yield no tokens.
     */
    fun extractTokens(text: String): List<String> {
        val normalized = normalize(text)
        return REGEX_TOKENS.findAll(normalized).map { it.value }.toList()
    }

    /**
     * Checks if pre-cleaned normalizedText contains pre-cleaned normPhrase on word boundaries.
     */
    private fun containsWholePhrase(cleanText: String, normPhrase: String): Boolean {
        if (normPhrase.isEmpty() || cleanText.length < normPhrase.length) return false
        return cleanText == normPhrase ||
                cleanText.startsWith("$normPhrase ") ||
                cleanText.endsWith(" $normPhrase") ||
                cleanText.contains(" $normPhrase ")
    }

    /**
     * Checks text or search query for adult content.
     */
    fun matchesText(text: String): Pair<Boolean, String?> {
        val trimmed = text.trim()
        if (trimmed.isEmpty()) return Pair(false, null)

        val normText = normalize(trimmed)
        val tokens = REGEX_TOKENS.findAll(normText).map { it.value }.toList()
        if (tokens.isEmpty()) return Pair(false, null)

        val tokenSet = tokens.toHashSet()
        val cleanText = REGEX_WHITESPACE.replace(REGEX_NON_WORD_PLUS.replace(normText, " "), " ").trim()

        // 1. Check all pre-normalized multi-word phrases first (custom + default)
        for ((normPhrase, original) in normalizedCustomPhrases) {
            if (containsWholePhrase(cleanText, normPhrase)) {
                return Pair(true, original)
            }
        }
        for ((normPhrase, original) in normalizedDefaultPhrases) {
            if (containsWholePhrase(cleanText, normPhrase)) {
                return Pair(true, original)
            }
        }

        // 2. Check standalone single words (O(1) hash lookup per token)
        val customSingles = normalizedCustomSingleWords
        val defaultSingles = normalizedDefaultSingleWords
        for (token in tokenSet) {
            val customMatch = customSingles[token]
            if (customMatch != null) return Pair(true, customMatch)
            val defaultMatch = defaultSingles[token]
            if (defaultMatch != null) return Pair(true, defaultMatch)
        }

        return Pair(false, null)
    }

    /**
     * Checks a URL for adult domains, search engine queries, or path tokens.
     */
    fun matchesUrl(urlStr: String): Pair<Boolean, String?> {
        try {
            if (isPlaceholder(urlStr)) return Pair(false, null)

            val fullUrl = if (urlStr.startsWith("http://", ignoreCase = true) ||
                urlStr.startsWith("https://", ignoreCase = true)
            ) urlStr else "https://$urlStr"

            val uri = Uri.parse(fullUrl)
            val host = uri.host?.lowercase(Locale.ROOT)?.removePrefix("www.") ?: ""

            if (host.isNotEmpty() && !isPlaceholder(host)) {
                // 1. Check host strictly against user-added custom domains first
                for (domain in customDomains) {
                    if (isDomainMatched(host, domain)) {
                        return Pair(true, domain)
                    }
                }

                // 2. Check host strictly against known adult domains
                for (domain in BLOCKED_DOMAINS) {
                    if (isDomainMatched(host, domain)) {
                        return Pair(true, domain)
                    }
                }
            }

            // 3. Extract search query parameter if user is on a search engine
            val searchParam = uri.getQueryParameter("q")
                ?: uri.getQueryParameter("query")
                ?: uri.getQueryParameter("p")
                ?: uri.getQueryParameter("text")
                ?: uri.getQueryParameter("search")

            if (!searchParam.isNullOrBlank()) {
                val decodedQuery = try {
                    URLDecoder.decode(searchParam, "UTF-8")
                } catch (e: Exception) {
                    searchParam
                }
                val queryMatch = matchesText(decodedQuery)
                if (queryMatch.first) {
                    return queryMatch
                }
            }

            // 4. Check decoded path ONLY if path has meaningful segments (not just root)
            val path = uri.path
            if (!path.isNullOrBlank() && path != "/") {
                val decodedPath = try {
                    URLDecoder.decode(path, "UTF-8")
                } catch (e: Exception) {
                    path
                }
                val pathMatch = matchesText(decodedPath)
                if (pathMatch.first) {
                    return pathMatch
                }
            }

            return Pair(false, null)
        } catch (e: Exception) {
            return matchesText(urlStr)
        }
    }

    /**
     * Universal matching entry point: handles URLs, search inputs, or page titles.
     */
    fun matches(input: String): Pair<Boolean, String?> {
        val trimmed = input.trim()
        if (trimmed.isEmpty() || isPlaceholder(trimmed)) return Pair(false, null)

        val lowerInput = trimmed.lowercase(Locale.ROOT)
            .removePrefix("https://")
            .removePrefix("http://")
            .removePrefix("www.")
            .trim()

        if (lowerInput.isEmpty() || isPlaceholder(lowerInput)) return Pair(false, null)

        // 1. Direct custom domain check (exact match or true subdomain)
        for (domain in customDomains) {
            val cleanDomain = domain.lowercase(Locale.ROOT).removePrefix("www.").trim()
            if (cleanDomain.length >= 3) {
                if (lowerInput == cleanDomain ||
                    lowerInput.startsWith("$cleanDomain/") ||
                    lowerInput.startsWith("$cleanDomain?") ||
                    lowerInput.startsWith("$cleanDomain#") ||
                    isDomainMatched(lowerInput, cleanDomain)
                ) {
                    return Pair(true, domain)
                }
            }
        }

        // 2. Direct built-in adult domain check
        for (domain in BLOCKED_DOMAINS) {
            val cleanDomain = domain.lowercase(Locale.ROOT).removePrefix("www.").trim()
            if (lowerInput == cleanDomain ||
                lowerInput.startsWith("$cleanDomain/") ||
                lowerInput.startsWith("$cleanDomain?") ||
                lowerInput.startsWith("$cleanDomain#") ||
                isDomainMatched(lowerInput, cleanDomain)
            ) {
                return Pair(true, domain)
            }
        }

        // 3. If it looks like a URL with path or query
        if (trimmed.startsWith("http://", ignoreCase = true) ||
            trimmed.startsWith("https://", ignoreCase = true) ||
            (trimmed.contains(".") && (trimmed.contains("/") || trimmed.contains("?")))
        ) {
            val urlRes = matchesUrl(trimmed)
            if (urlRes.first) return urlRes
        }

        // 4. Check as search text or keyword query
        return matchesText(trimmed)
    }
}
