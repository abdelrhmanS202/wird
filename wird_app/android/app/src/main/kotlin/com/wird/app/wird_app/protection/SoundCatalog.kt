package com.wird.app.wird_app.protection

import android.content.Context
import java.util.Calendar

data class SoundCatalogEntry(
    val id: String,
    val title: String,
    val sheikh: String,
    val category: String, // sleep, prayer, quran, friday, dhikr, temptation
    val rawName: String
)

object SoundCatalog {

    val ENTRIES = listOf(
        // Friday & Salawat
        SoundCatalogEntry("yaaimsale", "الصلاة على النبي ﷺ (مخصص)", "الصوت المعتمد", "friday", "yaaimsale"),
        SoundCatalogEntry("alafasy_salawat", "الصلاة على النبي ﷺ", "الشيخ مشاري العفاسي", "friday", "quran_salawat"),
        SoundCatalogEntry("alafasy_kahf", "واذكر ربك إذا نسيت (سورة الكهف)", "الشيخ مشاري العفاسي", "friday", "quran_wazkur"),

        // Sleep
        SoundCatalogEntry("alafasy_subata", "وجعلنا نومكم سباتاً", "الشيخ مشاري العفاسي", "sleep", "quran_subata"),

        // Quran
        SoundCatalogEntry("alafasy_tatmain", "ألا بذكر الله تطمئن القلوب", "الشيخ مشاري العفاسي", "quran", "quran_tatmain"),
        SoundCatalogEntry("alafasy_bismillah", "بسم الله الرحمن الرحيم", "الشيخ مشاري العفاسي", "quran", "quran_bismillah"),
        SoundCatalogEntry("alafasy_alhamdulillah", "الحمد لله رب العالمين", "الشيخ مشاري العفاسي", "quran", "quran_alhamdulillah"),
        SoundCatalogEntry("alafasy_ikhlas", "قل هو الله أحد", "الشيخ مشاري العفاسي", "quran", "quran_ikhlas"),
        SoundCatalogEntry("alafasy_inshirah", "ألم نشرح لك صدرك", "الشيخ مشاري العفاسي", "quran", "quran_inshirah"),

        // Tones
        SoundCatalogEntry("tone_gentle", "رنة هادئة ناعمة", "نغمة هادئة", "tones", "tone_gentle"),
        SoundCatalogEntry("tone_serene", "نغمة الصفاء والسكينة", "نغمة روحية", "tones", "tone_serene"),
        SoundCatalogEntry("tone_ping", "نقرة تنبيه سريعة", "نغمة سريعة", "tones", "tone_ping")
    )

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
            return customModeSound
        }

        // 2. Global user-selected sound
        val globalSelected = prefs.getString("selected_raw_sound", null)
        if (!globalSelected.isNullOrEmpty() && globalSelected != "tone_gentle" && globalSelected != "system") {
            return globalSelected
        }

        // 3. Check Friday condition - always default to yaaimsale on Friday
        val calendar = Calendar.getInstance()
        val isFriday = (calendar.get(Calendar.DAY_OF_WEEK) == Calendar.FRIDAY)
        if (isFriday && (mode == "dhikr" || mode == "friday")) {
            return "yaaimsale"
        }

        // 4. Default contextual mapping
        return when (mode) {
            "sleep" -> "quran_subata"
            "quran" -> "quran_tatmain"
            "friday" -> "yaaimsale"
            "prayer" -> "quran_bismillah"
            "temptation" -> "quran_wazkur"
            else -> "quran_wazkur"
        }
    }
}
