package com.wird.app.wird_app.protection

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.view.animation.AlphaAnimation
import android.view.animation.Animation
import android.view.animation.ScaleAnimation
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.wird.app.wird_app.MainActivity
import com.wird.app.wird_app.R

class SpiritualInterruptionActivity : ComponentActivity() {

    private lateinit var speechHelper: ProtectionSpeechHelper
    private var currentStage = 1 // 1: Istiatha, 2: Istighfar, 3: Completed
    private var isListening = false

    private lateinit var titleView: TextView
    private lateinit var reminderAyahView: TextView
    private lateinit var reminderMessageView: TextView
    private lateinit var targetPhraseView: TextView
    private lateinit var statusTextView: TextView
    private lateinit var micButton: FrameLayout
    private lateinit var micIcon: TextView
    private lateinit var pulseRing: View
    private lateinit var progressBar: ProgressBar
    private lateinit var audioIndicatorView: TextView
    private lateinit var audioControlBtn: TextView

    private var mediaPlayer: MediaPlayer? = null
    private var currentAyahIndex = 0
    private var currentRecitationItem: SpiritualAyahItem? = null
    private var isAudioPlaying = false

    private val handler = Handler(Looper.getMainLooper())

    companion object {
        const val EXTRA_BLOCKED_TARGET = "extra_blocked_target"
        const val EXTRA_INTERRUPTION_MODE = "extra_interruption_mode"
        const val PERMISSION_REQUEST_MIC = 1001

        const val MODE_TEMPTATION = "temptation"
        const val MODE_SLEEP = "sleep"
        const val MODE_PRAYER = "prayer"
        const val MODE_QURAN = "quran"
        const val MODE_WIRD = "wird"

        fun launch(context: Context, blockedTarget: String? = null, mode: String = MODE_TEMPTATION) {
            val intent = Intent(context, SpiritualInterruptionActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(EXTRA_BLOCKED_TARGET, blockedTarget)
                putExtra(EXTRA_INTERRUPTION_MODE, mode)
            }
            context.startActivity(intent)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        speechHelper = ProtectionSpeechHelper(this)
        renderForIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        stopActiveResourcesForRerender()
        renderForIntent(intent)
    }

    private fun stopActiveResourcesForRerender() {
        handler.removeCallbacksAndMessages(null)
        runCatching { speechHelper.stopListening() }
        isListening = false
        currentStage = 1
        runCatching { mediaPlayer?.stop() }
        runCatching { mediaPlayer?.release() }
        mediaPlayer = null
        isAudioPlaying = false
    }

    private fun renderForIntent(activeIntent: Intent) {
        val mode = activeIntent.getStringExtra(EXTRA_INTERRUPTION_MODE) ?: MODE_TEMPTATION
        val blockedTarget = activeIntent.getStringExtra(EXTRA_BLOCKED_TARGET)

        // Set status and nav bar colors based on mode
        when (mode) {
            MODE_SLEEP -> {
                window.statusBarColor = Color.parseColor("#0B132B")
                window.navigationBarColor = Color.parseColor("#0B132B")
            }
            MODE_PRAYER -> {
                window.statusBarColor = Color.parseColor("#083B29")
                window.navigationBarColor = Color.parseColor("#083B29")
            }
            MODE_QURAN, MODE_WIRD -> {
                window.statusBarColor = Color.parseColor("#064E3B")
                window.navigationBarColor = Color.parseColor("#064E3B")
            }
            else -> {
                window.statusBarColor = Color.parseColor("#083B29")
                window.navigationBarColor = Color.parseColor("#083B29")
            }
        }

        when (mode) {
            MODE_SLEEP -> buildSleepUi(blockedTarget)
            MODE_PRAYER -> buildPrayerUi(blockedTarget)
            MODE_QURAN, MODE_WIRD -> buildQuranUi(blockedTarget)
            else -> {
                val recitation = SpiritualRecitationCatalog.getNextRecitation()
                currentRecitationItem = recitation
                buildTemptationUi(blockedTarget, recitation)
                startRecitation(recitation)
            }
        }
    }

    // ==========================================
    // 1. SLEEP MODE UI (سَكَنُ الليل وورد النوم)
    // ==========================================
    private fun buildSleepUi(blockedTarget: String?) {
        val density = resources.displayMetrics.density
        fun dp(v: Float): Int = (v * density).toInt()

        val scrollView = ScrollView(this).apply {
            setBackgroundColor(Color.parseColor("#0B132B")) // Midnight dark navy
            isFillViewport = true
        }

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(28f), dp(48f), dp(28f), dp(36f))
            layoutDirection = View.LAYOUT_DIRECTION_RTL
        }

        // Moon / Stars Icon Badge
        val moonView = TextView(this).apply {
            text = "🌙"
            textSize = 52f
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(16f) }
        }
        root.addView(moonView)

        // Title
        val title = TextView(this).apply {
            text = "سَكَنُ الليل وراحة البدن 🌙"
            setTextColor(Color.WHITE)
            textSize = 23f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(12f) }
        }
        root.addView(title)

        // Peaceful Ayah
        val ayahView = TextView(this).apply {
            text = "﴿ وَجَعَلْنَا نَوْمَكُمْ سُبَاتًا • وَجَعَلْنَا اللَّيْلَ لِبَاسًا ﴾"
            setTextColor(Color.parseColor("#64B5F6")) // Soft tranquil sky blue
            textSize = 17f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(16f) }
        }
        root.addView(ayahView)

        // Gentle Message
        val messageView = TextView(this).apply {
            val targetHint = if (!blockedTarget.isNullOrEmpty()) "($blockedTarget)\n" else ""
            text = "${targetHint}حان موعد نومك لترتاح وتنعم بنوم صحي وعميق.. أُغلقت تطبيقات السوشيال ميديا لتهيئة بيئة هادئة لعينيك وعقلك، ولتستيقظ لصلاة الفجر بنشاط وبركة 🤲✨"
            setTextColor(Color.parseColor("#CFD8DC"))
            textSize = 14f
            gravity = Gravity.CENTER
            setLineSpacing(dp(4f).toFloat(), 1.25f)
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(24f) }
        }
        root.addView(messageView)

        // Athkar Box
        val athkarCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(18f), dp(16f), dp(18f), dp(16f))
            val bg = GradientDrawable().apply {
                setColor(Color.parseColor("#1C2541"))
                cornerRadius = dp(18f).toFloat()
                setStroke(dp(1.2f), Color.parseColor("#3A506B"))
            }
            background = bg
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(32f) }
        }

        val athkarTitle = TextView(this).apply {
            text = "دعاء النوم المأثور 📿"
            setTextColor(Color.parseColor("#90CAF9"))
            textSize = 13f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(8f) }
        }
        athkarCard.addView(athkarTitle)

        val athkarBody = TextView(this).apply {
            text = "« بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي، وَبِكَ أَرْفَعُهُ، فَإِنْ أَمْسَكْتَ نَفْسِي فَارْحَمْهَا، وَإِنْ أَرْسَلْتَهَا فَاحْفَظْهَا بِمَا تَحْفَظُ بِهِ عِبَادَكَ الصَّالِحِينَ »"
            setTextColor(Color.WHITE)
            textSize = 14f
            gravity = Gravity.CENTER
            setLineSpacing(dp(3f).toFloat(), 1.25f)
        }
        athkarCard.addView(athkarBody)
        root.addView(athkarCard)

        // Action: Close and Sleep Peacefully
        val sleepBtn = Button(this).apply {
            text = "إغلاق الهاتف والخلود للنوم 🛌"
            setTextColor(Color.WHITE)
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            val btnBg = GradientDrawable().apply {
                setColor(Color.parseColor("#3F51B5"))
                cornerRadius = dp(16f).toFloat()
            }
            background = btnBg
            setPadding(dp(24f), dp(14f), dp(24f), dp(14f))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(12f) }
            setOnClickListener {
                finish()
            }
        }
        root.addView(sleepBtn)

        val homeBtn = Button(this).apply {
            text = "العودة للشاشة الرئيسية 🌿"
            setTextColor(Color.parseColor("#B0BEC5"))
            textSize = 13f
            val btnBg = GradientDrawable().apply {
                setColor(Color.parseColor("#15FFFFFF"))
                cornerRadius = dp(14f).toFloat()
            }
            background = btnBg
            setPadding(dp(20f), dp(10f), dp(20f), dp(10f))
            setOnClickListener { finish() }
        }
        root.addView(homeBtn)

        scrollView.addView(root)
        setContentView(scrollView)
    }

    // ==========================================
    // 2. PRAYER MODE UI (موعد الصلاة المفروضة)
    // ==========================================
    private fun buildPrayerUi(blockedTarget: String?) {
        val density = resources.displayMetrics.density
        fun dp(v: Float): Int = (v * density).toInt()

        val scrollView = ScrollView(this).apply {
            setBackgroundColor(Color.parseColor("#083B29"))
            isFillViewport = true
        }

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(28f), dp(48f), dp(28f), dp(36f))
            layoutDirection = View.LAYOUT_DIRECTION_RTL
        }

        // Mosque Icon
        val mosqueView = TextView(this).apply {
            text = "🕌"
            textSize = 52f
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(16f) }
        }
        root.addView(mosqueView)

        val title = TextView(this).apply {
            text = "حيّ على الصلاة • قد قامت الصلاة 🕌"
            setTextColor(Color.WHITE)
            textSize = 22f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(12f) }
        }
        root.addView(title)

        val ayah = TextView(this).apply {
            text = "﴿ إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا ﴾"
            setTextColor(Color.parseColor("#D4AF37")) // Islamic Gold
            textSize = 17f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(16f) }
        }
        root.addView(ayah)

        val message = TextView(this).apply {
            val prayerName = blockedTarget ?: "الصلاة المفروضة"
            text = "حان الآن موعد: $prayerName 🕌\nالسوشيال ميديا محظورة وقت الفريضة.. ما عند الله خير وأبقى، ولا خير في عمل أو تصفح يلهي عن إجابة نداء الله."
            setTextColor(Color.parseColor("#E0E0E0"))
            textSize = 14f
            gravity = Gravity.CENTER
            setLineSpacing(dp(4f).toFloat(), 1.25f)
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(28f) }
        }
        root.addView(message)

        // Dhikr Callout
        val dhikrCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(18f), dp(14f), dp(18f), dp(14f))
            val bg = GradientDrawable().apply {
                setColor(Color.parseColor("#144D37"))
                cornerRadius = dp(18f).toFloat()
                setStroke(dp(1.2f), Color.parseColor("#D4AF37"))
            }
            background = bg
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(32f) }
        }

        val dhikrText = TextView(this).apply {
            text = "« أَقِمْ صلاتك تَسْتَقِمْ لك حياتك • الصلاة نور القلب وسكينة الروح 🤲 »"
            setTextColor(Color.WHITE)
            textSize = 14f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        }
        dhikrCard.addView(dhikrText)
        root.addView(dhikrCard)

        // Action: Pray Now
        val prayBtn = Button(this).apply {
            text = "الذهاب للوضوء والصلاة 🕌"
            setTextColor(Color.parseColor("#083B29"))
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            val btnBg = GradientDrawable().apply {
                setColor(Color.parseColor("#D4AF37"))
                cornerRadius = dp(16f).toFloat()
            }
            background = btnBg
            setPadding(dp(24f), dp(14f), dp(24f), dp(14f))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(12f) }
            setOnClickListener { finish() }
        }
        root.addView(prayBtn)

        val homeBtn = Button(this).apply {
            text = "العودة للشاشة الرئيسية 🌿"
            setTextColor(Color.WHITE)
            textSize = 13f
            val btnBg = GradientDrawable().apply {
                setColor(Color.parseColor("#20FFFFFF"))
                cornerRadius = dp(14f).toFloat()
            }
            background = btnBg
            setPadding(dp(20f), dp(10f), dp(20f), dp(10f))
            setOnClickListener { finish() }
        }
        root.addView(homeBtn)

        scrollView.addView(root)
        setContentView(scrollView)
    }

    // ==========================================
    // 3. QURAN WIRD MODE UI (وِرْد القرآن الكريم)
    // ==========================================
    private fun buildQuranUi(blockedTarget: String?) {
        val density = resources.displayMetrics.density
        fun dp(v: Float): Int = (v * density).toInt()

        val scrollView = ScrollView(this).apply {
            setBackgroundColor(Color.parseColor("#064E3B")) // Quran emerald
            isFillViewport = true
        }

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(28f), dp(48f), dp(28f), dp(36f))
            layoutDirection = View.LAYOUT_DIRECTION_RTL
        }

        val quranIcon = TextView(this).apply {
            text = "📖"
            textSize = 52f
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(16f) }
        }
        root.addView(quranIcon)

        val title = TextView(this).apply {
            text = "وِرْدُكَ القرآني بانتظارك 📖"
            setTextColor(Color.WHITE)
            textSize = 22f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(12f) }
        }
        root.addView(title)

        val ayah = TextView(this).apply {
            text = "﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾"
            setTextColor(Color.parseColor("#F59E0B")) // Warm Amber Gold
            textSize = 18f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(16f) }
        }
        root.addView(ayah)

        val message = TextView(this).apply {
            val targetHint = if (!blockedTarget.isNullOrEmpty()) "($blockedTarget)\n" else ""
            text = "${targetHint}تذكر عهدك المبارك مع كتاب الله.. دقائق معدودة في تلاوة آيات ربك خيرٌ وأبقى من ساعات تضيع سدى في تصفح المشتتات."
            setTextColor(Color.parseColor("#E0E0E0"))
            textSize = 14f
            gravity = Gravity.CENTER
            setLineSpacing(dp(4f).toFloat(), 1.25f)
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(28f) }
        }
        root.addView(message)

        // Action 1: Open Quran Directly in App
        val openQuranBtn = Button(this).apply {
            text = "فتح المصحف وإتمام الورد الآن 📖"
            setTextColor(Color.parseColor("#064E3B"))
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            val btnBg = GradientDrawable().apply {
                setColor(Color.parseColor("#F59E0B"))
                cornerRadius = dp(16f).toFloat()
            }
            background = btnBg
            setPadding(dp(24f), dp(14f), dp(24f), dp(14f))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(12f) }
            setOnClickListener {
                finish()
                val openIntent = Intent(this@SpiritualInterruptionActivity, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
                startActivity(openIntent)
            }
        }
        root.addView(openQuranBtn)

        val homeBtn = Button(this).apply {
            text = "العودة للشاشة الرئيسية 🌿"
            setTextColor(Color.WHITE)
            textSize = 13f
            val btnBg = GradientDrawable().apply {
                setColor(Color.parseColor("#20FFFFFF"))
                cornerRadius = dp(14f).toFloat()
            }
            background = btnBg
            setPadding(dp(20f), dp(10f), dp(20f), dp(10f))
            setOnClickListener { finish() }
        }
        root.addView(homeBtn)

        scrollView.addView(root)
        setContentView(scrollView)
    }

    // ==========================================
    // 4. TEMPTATION MODE UI (الاستعاذة والاستغفار للأبواب المخلة)
    // ==========================================
    private fun buildTemptationUi(blockedTarget: String?, recitation: SpiritualAyahItem) {
        val density = resources.displayMetrics.density
        fun dp(v: Float): Int = (v * density).toInt()

        val scrollView = ScrollView(this).apply {
            setBackgroundColor(Color.parseColor("#083B29")) // Deep emerald
            isFillViewport = true
        }

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(28f), dp(40f), dp(28f), dp(32f))
            layoutDirection = View.LAYOUT_DIRECTION_RTL
        }

        // Top Logo / Icon
        val logoView = ImageView(this).apply {
            setImageResource(R.mipmap.ic_launcher)
            val size = dp(64f)
            layoutParams = LinearLayout.LayoutParams(size, size).apply {
                bottomMargin = dp(18f)
            }
        }
        root.addView(logoView)

        // Header Title
        titleView = TextView(this).apply {
            text = "لحظة من فضلك.. 🌿"
            setTextColor(Color.WHITE)
            textSize = 24f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(12f) }
        }
        root.addView(titleView)

        // Quran Ayah Reminder
        reminderAyahView = TextView(this).apply {
            text = recitation.displayAyahText
            setTextColor(Color.parseColor("#D4AF37")) // Islamic Gold
            textSize = 17f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(12f) }
        }
        root.addView(reminderAyahView)

        // Motivating spiritual explanation
        reminderMessageView = TextView(this).apply {
            val targetHint = if (!blockedTarget.isNullOrEmpty()) "لحجب ($blockedTarget) لوجه الله 🌿\n" else ""
            text = "$targetHint${recitation.reflectionHint}"
            setTextColor(Color.parseColor("#E0E0E0"))
            textSize = 13.5f
            gravity = Gravity.CENTER
            setLineSpacing(dp(4f).toFloat(), 1f)
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(18f) }
        }
        root.addView(reminderMessageView)

        // Recitation Audio Bar
        val audioBar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(14f), dp(7f), dp(14f), dp(7f))
            val bg = GradientDrawable().apply {
                setColor(Color.parseColor("#26000000"))
                cornerRadius = dp(16f).toFloat()
                setStroke(dp(1f), Color.parseColor("#40D4AF37"))
            }
            background = bg
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(24f) }
        }

        audioIndicatorView = TextView(this).apply {
            text = "🔊 يتلو الآن: ياسر الدوسري 📖 (${recitation.surahName})"
            setTextColor(Color.parseColor("#D4AF37"))
            textSize = 12.5f
            typeface = Typeface.DEFAULT_BOLD
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { marginEnd = dp(12f) }
        }
        audioBar.addView(audioIndicatorView)

        audioControlBtn = TextView(this).apply {
            text = "⏸️ إيقاف"
            setTextColor(Color.WHITE)
            textSize = 12f
            setPadding(dp(8f), dp(4f), dp(8f), dp(4f))
            isClickable = true
            isFocusable = true
            setOnClickListener { toggleAudioPlayback() }
        }
        audioBar.addView(audioControlBtn)
        root.addView(audioBar)

        // Target Phrase Card
        val phraseCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(20f), dp(16f), dp(20f), dp(16f))
            val bg = GradientDrawable().apply {
                setColor(Color.parseColor("#144D37"))
                cornerRadius = dp(20f).toFloat()
                setStroke(dp(1.5f), Color.parseColor("#D4AF37"))
            }
            background = bg
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(32f) }
        }

        val stepHint = TextView(this).apply {
            text = "الخطوة الأولى: الاستعاذة بالله"
            setTextColor(Color.parseColor("#A3C2B3"))
            textSize = 12.5f
            gravity = Gravity.CENTER
        }
        phraseCard.addView(stepHint)

        targetPhraseView = TextView(this).apply {
            text = "أعوذ بالله من الشيطان الرجيم"
            setTextColor(Color.WHITE)
            textSize = 20f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, dp(8f), 0, dp(4f))
        }
        phraseCard.addView(targetPhraseView)
        root.addView(phraseCard)

        // Mic Button Area with Pulsing Ring
        val micContainer = FrameLayout(this).apply {
            val size = dp(110f)
            layoutParams = LinearLayout.LayoutParams(size, size).apply {
                bottomMargin = dp(20f)
            }
        }

        pulseRing = View(this).apply {
            val ringBg = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#33D4AF37"))
            }
            background = ringBg
            val size = dp(110f)
            layoutParams = FrameLayout.LayoutParams(size, size)
            visibility = View.INVISIBLE
        }
        micContainer.addView(pulseRing)

        micButton = FrameLayout(this).apply {
            val btnBg = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#D4AF37"))
            }
            background = btnBg
            val size = dp(84f)
            val params = FrameLayout.LayoutParams(size, size).apply {
                gravity = Gravity.CENTER
            }
            layoutParams = params
            isClickable = true
            isFocusable = true
            setOnClickListener { handleMicClick() }
        }

        micIcon = TextView(this).apply {
            text = "🎙️"
            textSize = 34f
            gravity = Gravity.CENTER
            layoutParams = FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        }
        micButton.addView(micIcon)
        micContainer.addView(micButton)
        root.addView(micContainer)

        // Status / Instructions
        statusTextView = TextView(this).apply {
            text = "اضغط على الميكروفون ثم انطق الاستعاذة بالله"
            setTextColor(Color.parseColor("#D0E5DC"))
            textSize = 13.5f
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(24f) }
        }
        root.addView(statusTextView)

        // Audio Progress Bar
        progressBar = ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply {
            isIndeterminate = true
            visibility = View.INVISIBLE
            layoutParams = LinearLayout.LayoutParams(
                dp(180f),
                dp(6f)
            ).apply { bottomMargin = dp(28f) }
        }
        root.addView(progressBar)

        // Dismiss / Return to Safety button
        val returnBtn = Button(this).apply {
            text = "الرجوع والابتعاد عن الشبهات 🛡️"
            setTextColor(Color.WHITE)
            textSize = 13f
            typeface = Typeface.DEFAULT_BOLD
            val btnBg = GradientDrawable().apply {
                setColor(Color.parseColor("#26FFFFFF"))
                cornerRadius = dp(16f).toFloat()
            }
            background = btnBg
            setPadding(dp(20f), dp(10f), dp(20f), dp(10f))
            setOnClickListener {
                finish()
            }
        }
        root.addView(returnBtn)

        scrollView.addView(root)
        setContentView(scrollView)
    }

    private fun handleMicClick() {
        if (isListening) {
            stopListening()
            return
        }

        try {
            if (mediaPlayer?.isPlaying == true) {
                mediaPlayer?.pause()
                isAudioPlaying = false
                updateAudioControlUi()
            }
        } catch (e: Exception) {}

        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO)
            != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.RECORD_AUDIO),
                PERMISSION_REQUEST_MIC
            )
            return
        }

        startListening()
    }

    private fun startRecitation(item: SpiritualAyahItem) {
        currentRecitationItem = item
        currentAyahIndex = 0
        playAyahAt(currentAyahIndex)
    }

    private fun playAyahAt(index: Int) {
        val item = currentRecitationItem ?: return
        if (index >= item.audioUrls.size) {
            currentAyahIndex = 0
            playAyahAt(0)
            return
        }

        val url = item.audioUrls[index]
        var mp: MediaPlayer? = null
        try {
            runCatching { mediaPlayer?.release() }
            mediaPlayer = null
            mp = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .build()
                )
                setDataSource(url)
                setOnPreparedListener {
                    if (!isListening && !isFinishing) {
                        try {
                            start()
                            isAudioPlaying = true
                            updateAudioControlUi()
                        } catch (_: Exception) {
                            showAudioErrorUi()
                        }
                    }
                }
                setOnCompletionListener {
                    currentAyahIndex++
                    playAyahAt(currentAyahIndex)
                }
                setOnErrorListener { player, _, _ ->
                    runCatching { player.release() }
                    if (mediaPlayer === player) mediaPlayer = null
                    isAudioPlaying = false
                    showAudioErrorUi()
                    true
                }
                prepareAsync()
            }
            mediaPlayer = mp
        } catch (e: Exception) {
            runCatching { mp?.release() }
            mediaPlayer = null
            isAudioPlaying = false
            showAudioErrorUi()
            e.printStackTrace()
        }
    }

    private fun showAudioErrorUi() {
        runOnUiThread {
            if (!::audioControlBtn.isInitialized || !::audioIndicatorView.isInitialized) return@runOnUiThread
            audioControlBtn.text = "▶️ إعادة المحاولة"
            audioIndicatorView.text = "🔇 تعذر تحميل التلاوة (تحقق من الاتصال)"
        }
    }

    private fun toggleAudioPlayback() {
        val player = mediaPlayer
        if (player == null) {
            playAyahAt(currentAyahIndex)
            return
        }
        try {
            if (player.isPlaying) {
                player.pause()
                isAudioPlaying = false
            } else {
                player.start()
                isAudioPlaying = true
            }
            updateAudioControlUi()
        } catch (_: Exception) {
            isAudioPlaying = false
            showAudioErrorUi()
        }
    }

    private fun updateAudioControlUi() {
        runOnUiThread {
            val item = currentRecitationItem
            val sName = item?.surahName ?: "القرآن الكريم"
            if (isAudioPlaying) {
                audioControlBtn.text = "⏸️ إيقاف"
                audioIndicatorView.text = "🔊 يتلو الآن: ياسر الدوسري 📖 ($sName)"
            } else {
                audioControlBtn.text = "▶️ تشغيل"
                audioIndicatorView.text = "🔇 تلاوة متوقفة مؤقتاً"
            }
        }
    }

    private fun startListening() {
        isListening = true
        progressBar.visibility = View.VISIBLE
        startPulsing()

        val targetPhrase = if (currentStage == 1) {
            ProtectionSpeechHelper.TARGET_ISTIATHA
        } else {
            ProtectionSpeechHelper.TARGET_ISTIGHFAR
        }

        statusTextView.text = "استمع إليك الآن.. انطق بوضوح 🎙️"
        statusTextView.setTextColor(Color.parseColor("#FFEB3B"))

        speechHelper.startListening(targetPhrase, object : ProtectionSpeechHelper.SpeechCallback {
            override fun onReady() {}

            override fun onRmsChanged(rmsdB: Float) {
                val scale = 1.0f + (rmsdB / 18.0f).coerceIn(0.0f, 0.45f)
                micButton.scaleX = scale
                micButton.scaleY = scale
            }

            override fun onPartialResult(text: String) {
                runOnUiThread {
                    if (text.isNotBlank()) {
                        statusTextView.text = "نسمعك: $text..."
                    }
                }
            }

            override fun onResult(text: String, isMatch: Boolean, matchedTarget: String) {
                runOnUiThread {
                    stopListening()
                    if (isMatch) {
                        onStageSuccess(text)
                    } else {
                        onStageFailure(text)
                    }
                }
            }

            override fun onError(errorCode: Int, message: String) {
                runOnUiThread {
                    stopListening()
                    statusTextView.text = "لم يتم التقاط الصوت بوضوح، اضغط على الميكروفون وأعد النطق."
                    statusTextView.setTextColor(Color.parseColor("#FFCDD2"))
                }
            }
        })
    }

    private fun stopListening() {
        speechHelper.stopListening()
        stopPulsing()
        isListening = false
        progressBar.visibility = View.INVISIBLE
        statusTextView.text = "تم التوقف. اضغط على الميكروفون للمحاولة مجدداً."
        statusTextView.setTextColor(Color.parseColor("#D0E5DC"))
    }

    private fun onStageSuccess(spokenText: String) {
        if (currentStage == 1) {
            currentStage = 2
            statusTextView.text = "أحسنت الاستعاذة بالله! 🌿 الآن اذكر ربك واستغفره."
            statusTextView.setTextColor(Color.parseColor("#64BE30"))

            handler.postDelayed({
                targetPhraseView.text = "أستغفر الله"
                reminderAyahView.text = "﴿ وَاسْتَغْفِرُوا اللَّهَ إِنَّ اللَّهَ غَفُورٌ رَّحِيمٌ ﴾"
                statusTextView.text = "اضغط على الميكروفون وقل: أستغفر الله"
                statusTextView.setTextColor(Color.WHITE)
            }, 1200)

        } else if (currentStage == 2) {
            currentStage = 3
            statusTextView.text = "بارك الله فيك وثبّت قلبك وجعلك من المستغفرين بالأسحار 🤲✨"
            statusTextView.setTextColor(Color.parseColor("#64BE30"))
            targetPhraseView.text = "استغفرت الله العظيم 🤍"

            try {
                val prefs = getSharedPreferences("wird_protection_prefs", Context.MODE_PRIVATE)
                val victories = prefs.getInt("completed_victories", 0) + 1
                prefs.edit().putInt("completed_victories", victories).apply()
            } catch (e: Exception) {}

            Toast.makeText(this, "هنيئاً لك ذكر الله والاستعاذة به 🌿", Toast.LENGTH_LONG).show()

            handler.postDelayed({
                finish()
            }, 2500)
        }
    }

    private fun onStageFailure(spokenText: String) {
        val target = if (currentStage == 1) "أعوذ بالله من الشيطان الرجيم" else "أستغفر الله"
        statusTextView.text = if (spokenText.isNotEmpty()) {
            "سمعت: \"$spokenText\".. يرجى قول: ($target) بوضوح 🌿"
        } else {
            "لم يتم التحقق من الصوت بوضوح، اضغط على الميكروفون وأعد المحاولة."
        }
        statusTextView.setTextColor(Color.parseColor("#FFCC80"))
    }

    private fun startPulsing() {
        pulseRing.visibility = View.VISIBLE
        val anim = ScaleAnimation(
            1.0f, 1.35f, 1.0f, 1.35f,
            Animation.RELATIVE_TO_SELF, 0.5f,
            Animation.RELATIVE_TO_SELF, 0.5f
        ).apply {
            duration = 800
            repeatCount = Animation.INFINITE
            repeatMode = Animation.REVERSE
        }
        pulseRing.startAnimation(anim)
    }

    private fun stopPulsing() {
        pulseRing.clearAnimation()
        pulseRing.visibility = View.INVISIBLE
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION_REQUEST_MIC) {
            if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                startListening()
            } else {
                statusTextView.text = "يتطلب التحقق الصوتي إذن الميكروفون لنطق الاستعاذة والذكر."
                statusTextView.setTextColor(Color.parseColor("#FFCDD2"))
            }
        }
    }

    override fun onDestroy() {
        try {
            mediaPlayer?.stop()
            mediaPlayer?.release()
            mediaPlayer = null
        } catch (e: Exception) {}
        speechHelper.stopListening()
        handler.removeCallbacksAndMessages(null)
        super.onDestroy()
    }
}
