package com.wird.app.wird_app.protection

import android.content.Context
import java.util.Calendar

data class SoundCatalogEntry(
    val id: String,
    val title: String,
    val sheikh: String,
    val category: String, // sleep, prayer, quran, friday, dhikr, temptation, tones
    val rawName: String
)

object SoundCatalog {

    // Synchronized 1:1 with wird_app/lib/core/services/sound_catalog.dart
    val ENTRIES = listOf(
        // Friday & Salawat
        SoundCatalogEntry("yaaimsale", "صلِّ على محمد ﷺ", "صوت مخصص", "friday", "sle_ai_mohmed"),
        SoundCatalogEntry("dosari_salawat", "الصلاة على النبي ﷺ", "الشيخ ياسر الدوسري", "friday", "quran_salawat_dosari"),
        SoundCatalogEntry("minshawi_salawat", "الصلاة على النبي ﷺ", "الشيخ محمد صديق المنشاوي", "friday", "quran_salawat_minshawi"),

        // Sleep
        SoundCatalogEntry("alafasy_subata", "وجعلنا نومكم سباتاً", "الشيخ مشاري العفاسي", "sleep", "quran_subata"),

        // Quran
        SoundCatalogEntry("alafasy_tatmain", "ألا بذكر الله تطمئن القلوب", "الشيخ مشاري العفاسي", "quran", "quran_tatmain"),
        SoundCatalogEntry("alafasy_bismillah", "بسم الله الرحمن الرحيم", "الشيخ مشاري العفاسي", "quran", "quran_bismillah"),
        SoundCatalogEntry("alafasy_fatihah", "الحمد لله رب العالمين", "الشيخ مشاري العفاسي", "quran", "quran_alhamdulillah"),
        SoundCatalogEntry("alafasy_ikhlas", "قل هو الله أحد", "الشيخ مشاري العفاسي", "quran", "quran_ikhlas"),
        SoundCatalogEntry("alafasy_inshirah", "ألم نشرح لك صدرك", "الشيخ مشاري العفاسي", "quran", "quran_inshirah"),

        // Prayer
        SoundCatalogEntry("makkah_adhan_short", "أذان الحرم المكي الشريف", "مؤذنو الحرم المكي", "prayer", "quran_bismillah"),

        // Temptation
        SoundCatalogEntry("dossari_warning", "استعاذة وتحذير رباني خاشع", "الشيخ مشاري العفاسي", "temptation", "quran_tatmain"),

        // Tones
        SoundCatalogEntry("tone_gentle", "رنة هادئة ناعمة", "نغمة هادئة", "tones", "tone_gentle"),
        SoundCatalogEntry("tone_serene", "نغمة الصفاء والسكينة", "نغمة روحية", "tones", "tone_serene"),
        SoundCatalogEntry("tone_ping", "نقرة تنبيه سريعة", "نغمة سريعة", "tones", "tone_ping")
    )

    private val ID_TO_RAW: Map<String, String> = ENTRIES.associate { it.id to it.rawName }

    fun resolveRawName(idOrRaw: String): String {
        if (idOrRaw == "system") return "system"
        return ID_TO_RAW[idOrRaw] ?: idOrRaw
    }

    fun getSoundForContext(context: Context, mode: String): String {
        val prefs = context.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)

        // 1. Check if user set a custom sound specifically for this mode
        val key = when (mode) {
            "sleep" -> "sound_sleep"
            "prayer" -> "sound_prayer"
            "quran" -> "sound_quran"
            "friday" -> "sound_friday"
            "temptation" -> "sound_temptation"
            else -> "sound_dhikr"
        }
        val customModeSound = prefs.getString(key, null)
        if (!customModeSound.isNullOrEmpty()) {
            return resolveRawName(customModeSound)
        }

        // 2. Check Friday condition - default to sle_ai_mohmed on Friday
        val calendar = Calendar.getInstance()
        val isFriday = (calendar.get(Calendar.DAY_OF_WEEK) == Calendar.FRIDAY)
        if (isFriday && (mode == "dhikr" || mode == "friday")) {
            return "sle_ai_mohmed"
        }

        // 3. Default contextual mapping
        return when (mode) {
            "sleep" -> "quran_subata"
            "quran" -> "quran_tatmain"
            "friday" -> "sle_ai_mohmed"
            "prayer" -> "tone_gentle"
            "temptation" -> "quran_tatmain"
            else -> "tone_serene"
        }
    }
}
