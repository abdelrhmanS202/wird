package com.wird.app.wird_app.protection

data class SpiritualAyahItem(
    val id: String,
    val category: String, // "hawa", "nafs", "qabr", "qiyamah", "jahannam"
    val surahName: String,
    val ayahRange: String,
    val displayAyahText: String,
    val reflectionHint: String,
    val audioUrls: List<String>
)

object SpiritualRecitationCatalog {

    private const val BASE_URL = "https://everyayah.com/data/Yasser_Ad-Dussary_128kbps"

    private fun formatUrl(surah: Int, ayah: Int): String {
        val s = surah.toString().padStart(3, '0')
        val a = ayah.toString().padStart(3, '0')
        return "$BASE_URL/$s$a.mp3"
    }

    val RECITATIONS: List<SpiritualAyahItem> = listOf(
        // ==========================================
        // 1. الهوى ومخالفة النفس (Al-Hawa & An-Nafs)
        // ==========================================

        // سورة النازعات (40 - 41) - نهي النفس عن الهوى
        SpiritualAyahItem(
            id = "naziat_hawa",
            category = "hawa",
            surahName = "سورة النازعات",
            ayahRange = "الآيات 40 - 41",
            displayAyahText = "﴿ وَأَمَّا مَنْ خَافَ مَقَامَ رَبِّهِ وَنَهَى النَّفْسَ عَنِ الْهَوَىٰ ۝ فَإِنَّ الْجَنَّةَ هِيَ الْمَأْوَىٰ ﴾",
            reflectionHint = "انهَ نفسك عن هذا الهوى الآن لوجه الله.. ومأواك الجنة بإذن الله 🌿",
            audioUrls = listOf(
                formatUrl(79, 40),
                formatUrl(79, 41)
            )
        ),

        // سورة يوسف (53) - إن النفس لأمارة بالسوء
        SpiritualAyahItem(
            id = "yusuf_nafs",
            category = "nafs",
            surahName = "سورة يوسف",
            ayahRange = "الآية 53",
            displayAyahText = "﴿ وَمَا أُبَرِّئُ نَفْسِي ۚ إِنَّ النَّفْسَ لَأَمَّارَةٌ بِالسُّوءِ إِلَّا مَا رَحِمَ رَبِّي ۚ إِنَّ رَبِّي غَفُورٌ رَّحِيمٌ ﴾",
            reflectionHint = "النفس أمارة بالسوء فلا تستسلم لوسوستها.. استعذ بالله واطلب رحمته ومغفرته 🤍",
            audioUrls = listOf(
                formatUrl(12, 53)
            )
        ),

        // سورة ص (26) - ولا تتبع الهوى فيضلك عن سبيل الله
        SpiritualAyahItem(
            id = "sad_hawa",
            category = "hawa",
            surahName = "سورة ص",
            ayahRange = "الآية 26",
            displayAyahText = "﴿ وَلَا تَتَّبِعِ الْهَوَىٰ فَيُضِلَّكَ عَن سَبِيلِ اللَّهِ ۚ إِنَّ الَّذِينَ يَضِلُّونَ عَن سَبِيلِ اللَّهِ لَهُمْ عَذَابٌ شَدِيدٌ بِمَا نَسُوا يَوْمَ الْحِسَابِ ﴾",
            reflectionHint = "اتباع الهوى يضل عن صراط الله ويُنسي يوم الحساب.. احذر وثبّت قلبك على طاعة الله 🛡️",
            audioUrls = listOf(
                formatUrl(38, 26)
            )
        ),

        // سورة الكهف (28) - ولا تطع من أغفلنا قلبه عن ذكرنا واتبع هواه
        SpiritualAyahItem(
            id = "kahf_hawa",
            category = "hawa",
            surahName = "سورة الكهف",
            ayahRange = "الآية 28",
            displayAyahText = "﴿ وَلَا تُطِعْ مَنْ أَغْفَلْنَا قَلْبَهُ عَن ذِكْرِنَا وَاتَّبَعَ هَوَاهُ وَكَانَ أَمْرُهُ فُرُطًا ﴾",
            reflectionHint = "لا تدع الغفلة والهوى يفرطان عليك دينك وآخرتك.. عُد إلى ذكر الله والقرآن ✨",
            audioUrls = listOf(
                formatUrl(18, 28)
            )
        ),

        // سورة الجاثية (23) - أفرأيت من اتخذ إلهه هواه
        SpiritualAyahItem(
            id = "jathiya_hawa",
            category = "hawa",
            surahName = "سورة الجاثية",
            ayahRange = "الآية 23",
            displayAyahText = "﴿ أَفَرَأَيْتَ مَنِ اتَّخَذَ إِلَٰهَهُ هَوَاهُ وَأَضَلَّهُ اللَّهُ عَلَىٰ عِلْمٍ وَخَتَمَ عَلَىٰ سَمْعِهِ وَقَلْبِهِ وَجَعَلَ عَلَىٰ بَصَرِهِ غِشَاوَةً فَمَن يَهْدِيهِ مِن بَعْدِ اللَّهِ ۚ أَفَلَا تَذَكَّرُونَ ﴾",
            reflectionHint = "إياك أن تجعل هواك معبوداً يوجّهك.. الله مولاك ولا مولى لك سواه 🌿",
            audioUrls = listOf(
                formatUrl(45, 23)
            )
        ),

        // سورة النور (30) - قل للمؤمنين يغضوا من أبصارهم
        SpiritualAyahItem(
            id = "nur_basar",
            category = "hawa",
            surahName = "سورة النور",
            ayahRange = "الآية 30",
            displayAyahText = "﴿ قُل لِّلْمُؤْمِنِينَ يَغُضُّوا مِنْ أَبْصَارِهِمْ وَيَحْفَظُوا فُرُوجَهُمْ ۚ ذَٰلِكَ أَزْكَىٰ لَهُمْ ۗ إِنَّ اللَّهَ خَبِيرٌ بِمَا يَصْنَعُونَ ﴾",
            reflectionHint = "غض بصرك الآن لله تسعد في قلبك وتزكو نفسك وتفز برضوان ربك 🌿",
            audioUrls = listOf(
                formatUrl(24, 30)
            )
        ),

        // سورة الفجر (27 - 30) - يا أيتها النفس المطمئنة
        SpiritualAyahItem(
            id = "fajr_nafs",
            category = "nafs",
            surahName = "سورة الفجر",
            ayahRange = "الآيات 27 - 30",
            displayAyahText = "﴿ يَا أَيَّتُهَا النَّفْسُ الْمُطْمَئِنَّةُ ۝ ارْجِعِي إِلَىٰ رَبِّكِ رَاضِيَةً مَّرْضِيَّةً ۝ فَادْخُلِي فِي عِبَادِي ۝ وَادْخُلِي جَنَّتِي ﴾",
            reflectionHint = "جاهد هواك لتكون نفساً مطمئنة ترجع إلى ربها راضية مرضية وادخل جنته 🤍",
            audioUrls = listOf(
                formatUrl(89, 27),
                formatUrl(89, 28),
                formatUrl(89, 29),
                formatUrl(89, 30)
            )
        ),

        // ==========================================
        // 2. القبر والموت وسكراته (Al-Qabr & Death)
        // ==========================================

        // سورة التكاثر (1 - 4) - ألهاكم التكاثر حتى زرتم المقابر
        SpiritualAyahItem(
            id = "takathur_qabr",
            category = "qabr",
            surahName = "سورة التكاثر",
            ayahRange = "الآيات 1 - 4",
            displayAyahText = "﴿ أَلْهَاكُمُ التَّكَاثُرُ ۝ حَتَّىٰ زُرْتُمُ الْمَقَابِرَ ۝ كَلَّا سَوْفَ تَعْلَمُونَ ۝ ثُمَّ كَلَّا سَوْفَ تَعْلَمُونَ ﴾",
            reflectionHint = "ألهاك تصفح الدنيا حتى تنزل في وحشة القبر؟ تدارك نفسك والفرصة أمامك الآن 🤍",
            audioUrls = listOf(
                formatUrl(102, 1),
                formatUrl(102, 2),
                formatUrl(102, 3),
                formatUrl(102, 4)
            )
        ),

        // سورة القيامة (26 - 30) - والتفت الساق بالساق
        SpiritualAyahItem(
            id = "qiyamah_taraqi",
            category = "qabr",
            surahName = "سورة القيامة",
            ayahRange = "الآيات 26 - 30",
            displayAyahText = "﴿ كَلَّا إِذَا بَلَغَتِ التَّرَاقِيَ ۝ وَقِيلَ مَنْ ۜ رَاقٍ ۝ وَظَنَّ أَنَّهُ الْفِرَاقُ ۝ وَالْتَفَّتِ السَّاقُ بِالسَّاقِ ۝ إِلَىٰ رَبِّكَ يَوْمَئِذٍ الْمَسَاقُ ﴾",
            reflectionHint = "تذكر يوم تبلغ الروح التراقي وتلتف الساق بالساق.. ما ينفعك إلا ما قدمت لله!",
            audioUrls = listOf(
                formatUrl(75, 26),
                formatUrl(75, 27),
                formatUrl(75, 28),
                formatUrl(75, 29),
                formatUrl(75, 30)
            )
        ),

        // سورة المؤمنون (99 - 100) - رب ارجعون لعلي أعمل صالحا
        SpiritualAyahItem(
            id = "muminun_barzakh",
            category = "qabr",
            surahName = "سورة المؤمنون",
            ayahRange = "الآيات 99 - 100",
            displayAyahText = "﴿ حَتَّىٰ إِذَا جَاءَ أَحَدَهُمُ الْمَوْتُ قَالَ رَبِّ ارْجِعُونِ ۝ لَعَلِّي أَعْمَلُ صَالِحًا فِيمَا تَرَكْتُ ۚ كَلَّا ۚ إِنَّهَا كَلِمَةٌ هُوَ قَائِلُهَا ۖ وَمِن وَرَائِهِم بَرْزَخٌ إِلَىٰ يَوْمِ يُبْعَثُونَ ﴾",
            reflectionHint = "تذكر أمنية الرجوع بعد الموت ولا رجوع! أنت الآن في زمن المهلة فاعمل صالحاً 🌿",
            audioUrls = listOf(
                formatUrl(23, 99),
                formatUrl(23, 100)
            )
        ),

        // سورة آل عمران (185) - كل نفس ذائقة الموت وما الحياة الدنيا إلا متاع الغرور
        SpiritualAyahItem(
            id = "imran_mawt",
            category = "qabr",
            surahName = "سورة آل عمران",
            ayahRange = "الآية 185",
            displayAyahText = "﴿ كُلُّ نَفْسٍ ذَائِقَةُ الْمَوْتِ ۗ وَإِنَّمَا تُوَفَّوْنَ أُجُورَكُمْ يَوْمَ الْقِيَامَةِ ۖ فَمَن زُحْزِحَ عَنِ النَّارِ وَأُدْخِلَ الْجَنَّةَ فَقَدْ فَازَ ۗ وَمَا الْحَيَاةُ الدُّنْيَا إِلَّا مَتَاعُ الْغُرُورِ ﴾",
            reflectionHint = "الدنيا متاع الغرور والموت قادم لا محالة.. والفوز الحقيقي هو النجاة من النار ودخول الجنة ✨",
            audioUrls = listOf(
                formatUrl(3, 185)
            )
        ),

        // سورة ق (16 - 19) - أقرب إليه من حبل الوريد وجاءت سكرة الموت
        SpiritualAyahItem(
            id = "qaf_muraqabah",
            category = "qabr",
            surahName = "سورة ق",
            ayahRange = "الآيات 16 - 19",
            displayAyahText = "﴿ وَلَقَدْ خَلَقْنَا الْإِنسَانَ وَنَعْلَمُ مَا تُوَسْوِسُ بِهِ نَفْسُهُ ۖ وَنَحْنُ أَقْرَبُ إِلَيْهِ مِنْ حَبْلِ الْوَرِيدِ ۝ إِذْ يَتَلَقَّى الْمُتَلَقِّيَانِ عَنِ الْيَمِينِ وَعَنِ الشِّمَالِ قَعِيدٌ ۝ مَّا يَلْفِظُ مِن قَوْلٍ إِلَّا لَدَيْهِ رَقِيبٌ عَتِيدٌ ۝ وَجَاءَتْ سَكْرَةُ الْمَوْتِ بِالْحَقِّ ﴾",
            reflectionHint = "الله أقرب إليك من حبل الوريد ويعلم خائنة الأعين.. وسكرة الموت تأتي بغتة!",
            audioUrls = listOf(
                formatUrl(50, 16),
                formatUrl(50, 17),
                formatUrl(50, 18),
                formatUrl(50, 19)
            )
        ),

        // ==========================================
        // 3. يوم الحساب وعرض الأعمال (Yawm Al-Hisab)
        // ==========================================

        // سورة الكهف (49) - ووضع الكتاب فترى المجرمين مشفقين
        SpiritualAyahItem(
            id = "kahf_kitab",
            category = "qiyamah",
            surahName = "سورة الكهف",
            ayahRange = "الآية 49",
            displayAyahText = "﴿ وَوُضِعَ الْكِتَابُ فَتَرَى الْمُجْرِمِينَ مُشْفِقِينَ مِمَّا فِيهِ وَيَقُولُونَ يَا وَيْلَتَنَا مَالِ هَٰذَا الْكِتَابِ لَا يُغَادِرُ صَغِيرَةً وَلَا كَبِيرَةً إِلَّا أَحْصَاهَا ۚ وَوَجَدُوا مَا عَمِلُوا حَاضِرًا ۗ وَلَا يَظْلِمُ رَبُّكَ أَحَدًا ﴾",
            reflectionHint = "كتاب لا يغادر صغيرة ولا كبيرة إلا أحصاها.. امحُ ذنوبك الآن بالتوبة والاستغفار ✨",
            audioUrls = listOf(
                formatUrl(18, 49)
            )
        ),

        // سورة الزلزلة (6 - 8) - فمن يعمل مثقال ذرة
        SpiritualAyahItem(
            id = "zalzalah_hisab",
            category = "qiyamah",
            surahName = "سورة الزلزلة",
            ayahRange = "الآيات 6 - 8",
            displayAyahText = "﴿ يَوْمَئِذٍ يَصْدُرُ النَّاسُ أَشْتَاتًا لِّيُرَوْا أَعْمَالَهُمْ ۝ فَمَن يَعْمَلْ مِثْقَالَ ذَرَّةٍ خَيْرًا يَرَهُ ۝ وَمَن يَعْمَلْ مِثْقَالَ ذَرَّةٍ شَرًّا يَرَهُ ﴾",
            reflectionHint = "كل نظرة وكل كبسة زر مسجلة بمثقال الذرة.. فاجعل صحيفتك تسرّك يوم القيامة!",
            audioUrls = listOf(
                formatUrl(99, 6),
                formatUrl(99, 7),
                formatUrl(99, 8)
            )
        ),

        // سورة يس (65) - اليوم نختم على أفواههم وتكلمنا أيديهم
        SpiritualAyahItem(
            id = "yasin_jawarih",
            category = "qiyamah",
            surahName = "سورة يس",
            ayahRange = "الآية 65",
            displayAyahText = "﴿ الْيَوْمَ نَخْتِمُ عَلَىٰ أَفْوَاهِهِمْ وَتُكَلِّمُنَا أَيْدِيهِمْ وَتَشْهَدُ أَرْجُلُهُم بِمَا كَانُوا يَكْسِبُونَ ﴾",
            reflectionHint = "يداك اللتان تمسكان الهاتف ستشهدان بما كتبتا ونقرتا.. فاجعلهما شاهدتين لك بالخير!",
            audioUrls = listOf(
                formatUrl(36, 65)
            )
        ),

        // سورة فصلت (21 - 22) - وقالوا لجلودهم لم شهدتم علينا
        SpiritualAyahItem(
            id = "fussilat_jild",
            category = "qiyamah",
            surahName = "سورة فصلت",
            ayahRange = "الآيات 21 - 22",
            displayAyahText = "﴿ وَقَالُوا لِجُلُودِهِمْ لِمَ شَهِدتُّمْ عَلَيْنَا ۖ قَالُوا أَنطَقَنَا اللَّهُ الَّذِي أَنطَقَ كُلَّ شَيْءٍ ۝ وَمَا كُنتُمْ تَسْتَتِرُونَ أَن يَشْهَدَ عَلَيْكُمْ سَمْعُكُمْ وَلَا أَبْصَارُكُمْ وَلَا جُلُودُكُمْ ﴾",
            reflectionHint = "البصر والسمع والجلد سينطقون بالحق.. فلا تجعل الله أهون الناظرين إليك!",
            audioUrls = listOf(
                formatUrl(41, 21),
                formatUrl(41, 22)
            )
        ),

        // سورة عبس (34 - 37) - يوم يفر المرء من أخيه وأمه وأبيه
        SpiritualAyahItem(
            id = "abasa_qiyamah",
            category = "qiyamah",
            surahName = "سورة عبس",
            ayahRange = "الآيات 34 - 37",
            displayAyahText = "﴿ يَوْمَ يَفِرُّ الْمَرْءُ مِنْ أَخِيهِ ۝ وَأُمِّهِ وَأَبِيهِ ۝ وَصَاحِبَتِهِ وَبَنِيهِ ۝ لِكُلِّ امْرِئٍ مِّنْهُمْ يَوْمَئِذٍ شَأْنٌ يُغْنِيهِ ﴾",
            reflectionHint = "يوم يفر الإنسان من أحب الناس إليه لهول المطلع.. فلا تشغل نفسك بما يوبق آخرتك!",
            audioUrls = listOf(
                formatUrl(80, 34),
                formatUrl(80, 35),
                formatUrl(80, 36),
                formatUrl(80, 37)
            )
        ),

        // سورة إبراهيم (42 - 44) - ولا تحسبن الله غافلا
        SpiritualAyahItem(
            id = "ibrahim_qiyamah",
            category = "qiyamah",
            surahName = "سورة إبراهيم",
            ayahRange = "الآيات 42 - 44",
            displayAyahText = "﴿ وَلَا تَحْسَبَنَّ اللَّهَ غَافِلًا عَمَّا يَعْمَلُ الظَّالِمُونَ ۚ إِنَّمَا يُؤَخِّرُهُمْ لِيَوْمٍ تَشْخَصُ فِيهِ الْأَبْصَارُ ۝ مُهْطِعِينَ مُقْنِعِي رُءُوسِهِمْ لَا يَرْتَدُّ إِلَيْهِمْ طَرْفُهُمْ ۖ وَأَفْئِدَتُهُمْ هَوَاءٌ ﴾",
            reflectionHint = "الله لا يغفل عن خلواتك.. ليوم تشخص فيه الأبصار وجلة خاشعة!",
            audioUrls = listOf(
                formatUrl(14, 42),
                formatUrl(14, 43),
                formatUrl(14, 44)
            )
        ),

        // سورة القيامة (13 - 15) - الإنسان على نفسه بصيرة
        SpiritualAyahItem(
            id = "qiyamah_baseerah",
            category = "qiyamah",
            surahName = "سورة القيامة",
            ayahRange = "الآيات 13 - 15",
            displayAyahText = "﴿ يُنَبَّأُ الْإِنسَانُ يَوْمَئِذٍ بِمَا قَدَّمَ وَأَخَّرَ ۝ بَلِ الْإِنسَانُ عَلَىٰ نَفْسِهِ بَصِيرَةٌ ۝ وَلَوْ أَلْقَىٰ مَعَاذِيرَهُ ﴾",
            reflectionHint = "أنت على نفسك بصيرة ولا تنفع الأعذار.. عُد إلى ربك تجده تواباً رحيماً 🤍",
            audioUrls = listOf(
                formatUrl(75, 13),
                formatUrl(75, 14),
                formatUrl(75, 15)
            )
        ),

        // ==========================================
        // 4. جهنم وأهوال العذاب (Jahannam & Torment)
        // ==========================================

        // سورة الحاقة (25 - 31) - يا ليتها كانت القاضية وخُذوه فغلوه
        SpiritualAyahItem(
            id = "haqqah_azab",
            category = "jahannam",
            surahName = "سورة الحاقة",
            ayahRange = "الآيات 25 - 31",
            displayAyahText = "﴿ وَأَمَّا مَنْ أُوتِيَ كِتَابَهُ بِشِمَالِهِ فَيَقُولُ يَا لَيْتَنِي لَمْ أُوتَ كِتَابِيَهْ ۝ وَلَمْ أَدْرِ مَا حِسَابِيَهْ ۝ يَا لَيْتَهَا كَانَتِ الْقَاضِيَةَ ۝ مَا أَغْنَىٰ عَنِّي مَالِيَهْ ۝ هَلَكَ عَنِّي سُلْطَانِيَهْ ۝ خُذُوهُ فَغُلُّوهُ ۝ ثُمَّ الْجَحِيمَ صَلُّوهُ ﴾",
            reflectionHint = "تذكر وقوفك وأخذ كتابك.. لا تبع الجنة بلحظة تندم عليها أبد الآبدين!",
            audioUrls = listOf(
                formatUrl(69, 25),
                formatUrl(69, 26),
                formatUrl(69, 27),
                formatUrl(69, 28),
                formatUrl(69, 29),
                formatUrl(69, 30),
                formatUrl(69, 31)
            )
        ),

        // سورة النازعات (34 - 39) - الطامة الكبرى وبروز الجحيم
        SpiritualAyahItem(
            id = "naziat_tammah",
            category = "jahannam",
            surahName = "سورة النازعات",
            ayahRange = "الآيات 34 - 39",
            displayAyahText = "﴿ فَإِذَا جَاءَتِ الطَّامَّةُ الْكُبْرَىٰ ۝ يَوْمَ يَتَذَكَّرُ الْإِنسَانُ مَا سَعَىٰ ۝ وَبُرِّزَتِ الْجَحِيمُ لِمَن يَرَىٰ ۝ فَأَمَّا مَن طَغَىٰ ۝ وَآثَرَ الْحَيَاةَ الدُّنْيَا ۝ فَإِنَّ الْجَحِيمَ هِيَ الْمَأْوَىٰ ﴾",
            reflectionHint = "تذكر مجيء الطامة وعرض الجحيم.. لا تؤثر شهوة الدنيا الفانية على آخرتك!",
            audioUrls = listOf(
                formatUrl(79, 34),
                formatUrl(79, 35),
                formatUrl(79, 36),
                formatUrl(79, 37),
                formatUrl(79, 38),
                formatUrl(79, 39)
            )
        ),

        // سورة النبأ (21 - 26) - إن جهنم كانت مرصادا
        SpiritualAyahItem(
            id = "naba_jahannam",
            category = "jahannam",
            surahName = "سورة النبأ",
            ayahRange = "الآيات 21 - 26",
            displayAyahText = "﴿ إِنَّ جَهَنَّمَ كَانَتْ مِرْصَادًا ۝ لِّلطَّاغِينَ مَآبًا ۝ لَّابِثِينَ فِيهَا أَحْقَابًا ۝ لَّا يَذُوقُونَ فِيهَا بَرْدًا وَلَا شَرَابًا ۝ إِلَّا حَمِيمًا وَغَسَّاقًا ۝ جَزَاءً وِفَاقًا ﴾",
            reflectionHint = "جهنم مرصاد للطاغين.. لا تطفئ نور إيمانك بلذة فانية عاقبتها حميم وغساق!",
            audioUrls = listOf(
                formatUrl(78, 21),
                formatUrl(78, 22),
                formatUrl(78, 23),
                formatUrl(78, 24),
                formatUrl(78, 25),
                formatUrl(78, 26)
            )
        ),

        // سورة الملك (6 - 8) - شهيق جهنم وغيظها
        SpiritualAyahItem(
            id = "mulk_jahannam",
            category = "jahannam",
            surahName = "سورة الملك",
            ayahRange = "الآيات 6 - 8",
            displayAyahText = "﴿ وَلِلَّذِينَ كَفَرُوا بِرَبِّهِمْ عَذَابُ جَهَنَّمَ ۖ وَبِئْسَ الْمَصِيرُ ۝ إِذَا أُلْقُوا فِيهَا سَمِعُوا لَهَا شَهِيقًا وَهِيَ تَفُورُ ۝ تَكَادُ تَمَيَّزُ مِنَ الْغَيْظِ ﴾",
            reflectionHint = "النار تغيظ وتفور.. فاستعذ بالله وتدرّع بالتقوى ينقذك الله منها 🛡️",
            audioUrls = listOf(
                formatUrl(67, 6),
                formatUrl(67, 7),
                formatUrl(67, 8)
            )
        )
    )

    private var currentIndex = 0

    @Synchronized
    fun getNextRecitation(): SpiritualAyahItem {
        val item = RECITATIONS[currentIndex % RECITATIONS.size]
        currentIndex++
        return item
    }

    /**
     * Randomly or specifically select a recitation based on the trigger context.
     */
    @Synchronized
    fun getRecitationForCategory(category: String): SpiritualAyahItem {
        val filtered = RECITATIONS.filter { it.category == category }
        return if (filtered.isNotEmpty()) {
            filtered.random()
        } else {
            getNextRecitation()
        }
    }
}
