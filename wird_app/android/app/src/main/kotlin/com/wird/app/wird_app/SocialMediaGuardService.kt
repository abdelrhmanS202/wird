package com.wird.app.wird_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import java.util.Calendar

class SocialMediaGuardService : Service() {

    companion object {
        const val CHANNEL_SERVICE_ID = "wird_guard_service_channel"
        const val CHANNEL_ALERT_ID = "wird_social_guard_alert_v7"
        const val SERVICE_NOTIFICATION_ID = 8801
        const val ALERT_NOTIFICATION_ID = 8802

        @Volatile
        var isRunning = false
            private set

        private var activeAlertMediaPlayer: android.media.MediaPlayer? = null
        private var activeAlertRingtone: android.media.Ringtone? = null

        private val SOCIAL_PACKAGES = com.wird.app.wird_app.protection.SocialPackagesCatalog.SOCIAL_PACKAGES

        const val MODE_DHIKR = "dhikr"
        const val MODE_SLEEP = "sleep"
        const val MODE_PRAYER = "prayer"
        const val MODE_QURAN = "quran"
        const val MODE_CUSTOM_WIRD = "custom_wird"
        const val MODE_FRIDAY = "friday"
        const val MODE_MORNING_ADHKAR = "morning_adhkar"
        const val MODE_EVENING_ADHKAR = "evening_adhkar"

        data class ContextualReminder(
            val title: String,
            val message: String,
            val mode: String,
            val defaultSound: String,
            val iconEmoji: String,
            val headerTitle: String,
            val primaryActionText: String,
            val secondaryActionText: String = "ذكرت الله 🤲"
        )

        data class CardTheme(
            val bgColor: Int,
            val strokeColor: Int,
            val titleTextColor: Int,
            val primaryBgColor: Int,
            val primaryTextColor: Int
        )

        // 1. أذكار يوم الجمعة المبارك والصلاة على النبي ﷺ (الصوت المعتمد: sle_ai_mohmed)
        val FRIDAY_REMINDERS = listOf(
            ContextualReminder(
                title = "﴿ إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ﴾",
                message = "أكثر من الصلاة على النبي ﷺ في يوم الجمعة واغتنم ساعة الإجابة.",
                mode = MODE_FRIDAY,
                defaultSound = "sle_ai_mohmed",
                iconEmoji = "",
                headerTitle = "وِرْد • يوم الجمعة",
                primaryActionText = "صلّيت على النبي ﷺ",
                secondaryActionText = "سورة الكهف"
            ),
            ContextualReminder(
                title = "﴿ وَاذْكُر رَّبَّكَ إِذَا نَسِيتَ ﴾",
                message = "لا تنسَ قراءة سورة الكهف والإكثار من الصلاة على نبينا محمد ﷺ.",
                mode = MODE_FRIDAY,
                defaultSound = "sle_ai_mohmed",
                iconEmoji = "",
                headerTitle = "وِرْد • يوم الجمعة",
                primaryActionText = "سورة الكهف",
                secondaryActionText = "صلّيت على النبي ﷺ"
            )
        )

        // 2. تذكير الليل وسكن البدن (10 مساءً)
        val NIGHT_REMINDERS = listOf(
            ContextualReminder(
                title = "﴿ وَجَعَلْنَا نَوْمَكُمْ سُبَاتًا ﴾",
                message = "حان وقت السكينة وأذكار النوم لتستيقظ لصلاة الفجر بنشاط.",
                mode = MODE_SLEEP,
                defaultSound = "quran_subata",
                iconEmoji = "",
                headerTitle = "وِرْد • وقت النوم",
                primaryActionText = "أذكار النوم",
                secondaryActionText = "إغلاق الهاتف"
            )
        )

        // 3. أذكار النهار المتنوعة
        val DAYTIME_REMINDERS = listOf(
            ContextualReminder(
                title = "﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾",
                message = "دقائق مع كلام الله وذكره خير من تصفح الشاشات.",
                mode = MODE_QURAN,
                defaultSound = "quran_tatmain",
                iconEmoji = "",
                headerTitle = "وِرْد • الورد القرآني",
                primaryActionText = "افتح الورد",
                secondaryActionText = "ذكرت الله"
            ),
            ContextualReminder(
                title = "﴿ إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ﴾",
                message = "خذ لحظة وصلِّ على حبيبك المصطفى ﷺ.",
                mode = MODE_DHIKR,
                defaultSound = "sle_ai_mohmed",
                iconEmoji = "",
                headerTitle = "وِرْد • الصلاة على النبي ﷺ",
                primaryActionText = "صلّيت على النبي ﷺ",
                secondaryActionText = "فتح الورد"
            ),
            ContextualReminder(
                title = "﴿ وَاذْكُر رَّبَّكَ إِذَا نَسِيتَ ﴾",
                message = "رطّب لسانك الآن بدقيقة استغفار وتسبيح.",
                mode = MODE_DHIKR,
                defaultSound = "tone_serene",
                iconEmoji = "",
                headerTitle = "وِرْد • تذكرة",
                primaryActionText = "ذكرت الله",
                secondaryActionText = "فتح الورد"
            ),
            ContextualReminder(
                title = "« سُبْحَانَ اللَّهِ وَبِحَمْدِهِ ، سُبْحَانَ اللَّهِ الْعَظِيمِ »",
                message = "كلمتان خفيفتان على اللسان، ثقيلتان في الميزان.",
                mode = MODE_DHIKR,
                defaultSound = "tone_serene",
                iconEmoji = "",
                headerTitle = "وِرْد • تسبيح",
                primaryActionText = "سبّحت الله",
                secondaryActionText = "فتح الورد"
            ),
            ContextualReminder(
                title = "﴿ أَلَمْ نَشْرَحْ لَكَ صَدْرَكَ ﴾",
                message = "استعن بالله واغتنم وقتك فيما يقربك إليه.",
                mode = MODE_DHIKR,
                defaultSound = "quran_inshirah",
                iconEmoji = "",
                headerTitle = "وِرْد • تذكرة",
                primaryActionText = "الحمد لله",
                secondaryActionText = "فتح الورد"
            )
        )

        private val CONTEXTUAL_REMINDERS = FRIDAY_REMINDERS + NIGHT_REMINDERS + DAYTIME_REMINDERS

        private var currentOverlayView: View? = null
        private val overlayHandler = Handler(Looper.getMainLooper())
        private var fridayIndex = 0
        private var nightIndex = 0
        private var dayIndex = 0

        fun getAppropriateReminder(): ContextualReminder {
            val calendar = Calendar.getInstance()
            val isFriday = (calendar.get(Calendar.DAY_OF_WEEK) == Calendar.FRIDAY)

            return if (isFriday) {
                FRIDAY_REMINDERS[fridayIndex++ % FRIDAY_REMINDERS.size]
            } else {
                DAYTIME_REMINDERS[dayIndex++ % DAYTIME_REMINDERS.size]
            }
        }

        fun startService(context: Context) {
            context.applicationContext.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                .edit()
                .putBoolean("social_guard_enabled", true)
                .apply()
            val intent = Intent(context, SocialMediaGuardService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stopService(context: Context) {
            context.applicationContext.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                .edit()
                .putBoolean("social_guard_enabled", false)
                .apply()
            stopAlertAudio()
            val intent = Intent(context, SocialMediaGuardService::class.java)
            context.stopService(intent)
        }

        private fun stopAlertAudio() {
            runCatching { activeAlertMediaPlayer?.stop() }
            runCatching { activeAlertMediaPlayer?.release() }
            activeAlertMediaPlayer = null
            runCatching { activeAlertRingtone?.stop() }
            activeAlertRingtone = null
        }

        fun triggerTestAlert(context: Context) {
            val reminder = getAppropriateReminder()
            showAlertNotification(
                context = context,
                title = reminder.title,
                message = reminder.message,
                mode = reminder.mode,
                preferredSound = reminder.defaultSound,
                headerTitle = reminder.headerTitle
            )
            showMindfulOverlay(context, reminder)
        }

        fun buildAdhkarReminder(isSabah: Boolean): ContextualReminder {
            return if (isSabah) {
                ContextualReminder(
                    title = "أذكار الصباح",
                    message = "أصبحنا وأصبح الملك لله.. ابدأ يومك بذكر الله.",
                    mode = MODE_MORNING_ADHKAR,
                    defaultSound = "tone_serene",
                    iconEmoji = "",
                    headerTitle = "وِرْد • أذكار الصباح",
                    primaryActionText = "افتح الأذكار",
                    secondaryActionText = "قرأت"
                )
            } else {
                ContextualReminder(
                    title = "أذكار المساء",
                    message = "أمسينا وأمسى الملك لله.. خذ لحظات مع أذكار المساء.",
                    mode = MODE_EVENING_ADHKAR,
                    defaultSound = "tone_serene",
                    iconEmoji = "",
                    headerTitle = "وِرْد • أذكار المساء",
                    primaryActionText = "افتح الأذكار",
                    secondaryActionText = "قرأت"
                )
            }
        }

        fun triggerTestAdhkarReminder(context: Context, isSabah: Boolean) {
            val reminder = buildAdhkarReminder(isSabah)
            showAlertNotification(
                context = context,
                title = reminder.title,
                message = reminder.message,
                mode = reminder.mode,
                preferredSound = reminder.defaultSound,
                headerTitle = reminder.headerTitle
            )
            showMindfulOverlay(context, reminder)
        }

        fun showAlertNotification(
            context: Context,
            title: String,
            message: String,
            mode: String = MODE_DHIKR,
            preferredSound: String? = null,
            headerTitle: String? = null
        ) {
            val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return

            createChannels(context)

            val am = context.getSystemService(Context.AUDIO_SERVICE) as? android.media.AudioManager
            val ringerMode = am?.ringerMode ?: android.media.AudioManager.RINGER_MODE_NORMAL
            val notifVol = am?.getStreamVolume(android.media.AudioManager.STREAM_NOTIFICATION) ?: 1

            // 1. Play sound only when device is in normal mode with audible notification volume
            if (ringerMode == android.media.AudioManager.RINGER_MODE_NORMAL && notifVol > 0) {
                stopAlertAudio()
                try {
                    val rawName = preferredSound ?: com.wird.app.wird_app.protection.SoundCatalog.getSoundForContext(context, mode)
                    val notifAttrs = android.media.AudioAttributes.Builder()
                        .setUsage(android.media.AudioAttributes.USAGE_NOTIFICATION)
                        .setContentType(android.media.AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()

                    if (rawName != "system") {
                        val resId = context.resources.getIdentifier(rawName, "raw", context.packageName)
                        if (resId != 0) {
                            var mp: android.media.MediaPlayer? = null
                            try {
                                context.resources.openRawResourceFd(resId)?.use { afd ->
                                    mp = android.media.MediaPlayer().apply {
                                        setAudioAttributes(notifAttrs)
                                        setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                                        setOnCompletionListener { player ->
                                            runCatching { player.release() }
                                            if (activeAlertMediaPlayer === player) activeAlertMediaPlayer = null
                                        }
                                        setOnErrorListener { player, _, _ ->
                                            runCatching { player.release() }
                                            if (activeAlertMediaPlayer === player) activeAlertMediaPlayer = null
                                            true
                                        }
                                        setOnPreparedListener { player ->
                                            runCatching { player.start() }.onFailure {
                                                runCatching { player.release() }
                                                if (activeAlertMediaPlayer === player) activeAlertMediaPlayer = null
                                            }
                                        }
                                        isLooping = false
                                        prepareAsync()
                                    }
                                    activeAlertMediaPlayer = mp
                                }
                            } catch (e: Exception) {
                                runCatching { mp?.release() }
                                if (activeAlertMediaPlayer === mp) activeAlertMediaPlayer = null
                                e.printStackTrace()
                            }
                        }
                    } else {
                        val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                        val ringtone = RingtoneManager.getRingtone(context, soundUri)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                            ringtone?.audioAttributes = notifAttrs
                        }
                        activeAlertRingtone = ringtone
                        ringtone?.play()
                    }
                } catch (e: Exception) {
                    e.printStackTrace()
                }
            }

            // 2. Trigger vibration only when not in Silent mode
            if (ringerMode != android.media.AudioManager.RINGER_MODE_SILENT) {
                try {
                    val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
                    val pattern = longArrayOf(0, 300, 150, 300)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        vibrator?.vibrate(VibrationEffect.createWaveform(pattern, -1))
                    } else {
                        @Suppress("DEPRECATION")
                        vibrator?.vibrate(pattern, -1)
                    }
                } catch (e: Exception) {
                    e.printStackTrace()
                }
            }

            // 3. Open Intent
            val openIntent = Intent(context, MainActivity::class.java).apply {
                when (mode) {
                    MODE_MORNING_ADHKAR -> {
                        action = Intent.ACTION_VIEW
                        data = android.net.Uri.parse("wird://open_sabah_adhkar?mark_done=1")
                    }
                    MODE_EVENING_ADHKAR -> {
                        action = Intent.ACTION_VIEW
                        data = android.net.Uri.parse("wird://open_masaa_adhkar?mark_done=1")
                    }
                }
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                ALERT_NOTIFICATION_ID,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            )

            // 4. Secondary Action / Dismiss Intent
            val isAdhkarMode = (mode == MODE_MORNING_ADHKAR || mode == MODE_EVENING_ADHKAR)
            val secondaryIntent = if (isAdhkarMode) {
                Intent(context, WirdAlarmReceiver::class.java).apply {
                    action = WirdAlarmReceiver.ACTION_MARK_ADHKAR_DONE
                    putExtra("category", if (mode == MODE_MORNING_ADHKAR) "sabah" else "masaa")
                }
            } else {
                Intent(context, WirdAlarmReceiver::class.java).apply {
                    action = WirdAlarmReceiver.ACTION_DISMISS_ALARM
                }
            }
            val secondaryPendingIntent = PendingIntent.getBroadcast(
                context,
                if (isAdhkarMode) ALERT_NOTIFICATION_ID + 7 else ALERT_NOTIFICATION_ID + 5,
                secondaryIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            )

            val displayHeader = headerTitle ?: when (mode) {
                MODE_SLEEP -> "وِرْد • سَكَنُ الليل والراحة 🌙"
                MODE_PRAYER -> "وِرْد • حيّ على الصلاة 🕌"
                MODE_QURAN -> "وِرْد • وقت الورد القرآني 📖"
                MODE_MORNING_ADHKAR -> "وِرْد • إشراقة أذكار الصباح ☀️"
                MODE_EVENING_ADHKAR -> "وِرْد • نفحات أذكار المساء 🌇"
                else -> "وِرْد • تذكرة طيبة 🌿"
            }

            val primaryActionLabel = when (mode) {
                MODE_SLEEP -> "🛌 إغلاق للنوم"
                MODE_PRAYER -> "🕌 الذهاب للصلاة"
                MODE_QURAN -> "📖 فتح المصحف"
                MODE_FRIDAY -> "🌸 الصلاة على النبي"
                MODE_MORNING_ADHKAR -> "☀️ افتح الأذكار"
                MODE_EVENING_ADHKAR -> "🌇 افتح الأذكار"
                else -> "🤲 ذكرت الله"
            }

            val secondaryActionLabel = if (isAdhkarMode) "✅ قرأت" else "✕ إغلاق"

            val accentColor = when (mode) {
                MODE_SLEEP -> Color.parseColor("#3F51B5")
                MODE_PRAYER -> Color.parseColor("#083B29")
                MODE_QURAN -> Color.parseColor("#064E3B")
                MODE_FRIDAY -> Color.parseColor("#8E24AA")
                MODE_MORNING_ADHKAR -> Color.parseColor("#D97706")
                MODE_EVENING_ADHKAR -> Color.parseColor("#6D28D9")
                else -> Color.parseColor("#1B5E20")
            }

            val builder = NotificationCompat.Builder(context, CHANNEL_ALERT_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(displayHeader)
                .setContentText(title)
                .setStyle(
                    NotificationCompat.BigTextStyle()
                        .setBigContentTitle(displayHeader)
                        .bigText("$title\n\n$message")
                        .setSummaryText("حارس الوقت والورد 🛡️")
                )
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setColor(accentColor)
                .setAutoCancel(true)
                .setContentIntent(pendingIntent)
                .addAction(
                    android.R.drawable.ic_menu_agenda,
                    primaryActionLabel,
                    pendingIntent
                )
                .addAction(
                    android.R.drawable.ic_menu_close_clear_cancel,
                    secondaryActionLabel,
                    secondaryPendingIntent
                )

            notificationManager.notify(ALERT_NOTIFICATION_ID, builder.build())
        }

        fun showMindfulOverlay(context: Context, title: String, message: String, mode: String = MODE_DHIKR) {
            val reminder = ContextualReminder(
                title = title,
                message = message,
                mode = mode,
                defaultSound = "tone_gentle",
                iconEmoji = when (mode) {
                    MODE_SLEEP -> "🌙"
                    MODE_PRAYER -> "🕌"
                    MODE_QURAN -> "📖"
                    else -> "🌿"
                },
                headerTitle = when (mode) {
                    MODE_SLEEP -> "وِرْد • سَكَنُ الليل"
                    MODE_PRAYER -> "وِرْد • حيّ على الصلاة"
                    MODE_QURAN -> "وِرْد • وقت الورد"
                    else -> "وِرْد • تذكرة طيبة"
                },
                primaryActionText = when (mode) {
                    MODE_SLEEP -> "إغلاق الهاتف للنوم 🛌"
                    MODE_PRAYER -> "الذهاب للوضوء والصلاة 🕌"
                    MODE_QURAN -> "افتح الورد الآن 📖"
                    else -> "سبّحت وذكرت الله 🤲"
                },
                secondaryActionText = when (mode) {
                    MODE_SLEEP -> "أذكار النوم 📿"
                    MODE_PRAYER -> "إغلاق ✕"
                    MODE_QURAN -> "ذكرت الله 🤲"
                    else -> "فتح الورد 📖"
                }
            )
            showMindfulOverlay(context, reminder)
        }

        fun showMindfulOverlay(context: Context, reminder: ContextualReminder) {
            val appCtx = context.applicationContext
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(appCtx)) {
                return
            }

            overlayHandler.post {
                try {
                    dismissOverlayImmediate(appCtx)

                    val windowManager = appCtx.getSystemService(Context.WINDOW_SERVICE) as? WindowManager ?: return@post
                    val density = appCtx.resources.displayMetrics.density
                    fun dp(v: Float): Int = (v * density).toInt()

                    val theme = when (reminder.mode) {
                        MODE_SLEEP -> CardTheme(
                            bgColor = Color.parseColor("#EB0B1324"),
                            strokeColor = Color.TRANSPARENT,
                            titleTextColor = Color.parseColor("#BAE6FD"),
                            primaryBgColor = Color.parseColor("#2563EB"),
                            primaryTextColor = Color.WHITE
                        )
                        MODE_FRIDAY -> CardTheme(
                            bgColor = Color.parseColor("#EB1D1030"),
                            strokeColor = Color.TRANSPARENT,
                            titleTextColor = Color.parseColor("#F5D0FE"),
                            primaryBgColor = Color.parseColor("#9333EA"),
                            primaryTextColor = Color.WHITE
                        )
                        MODE_PRAYER -> CardTheme(
                            bgColor = Color.parseColor("#EB071F15"),
                            strokeColor = Color.TRANSPARENT,
                            titleTextColor = Color.parseColor("#A7F3D0"),
                            primaryBgColor = Color.parseColor("#059669"),
                            primaryTextColor = Color.WHITE
                        )
                        MODE_QURAN -> CardTheme(
                            bgColor = Color.parseColor("#EB082017"),
                            strokeColor = Color.TRANSPARENT,
                            titleTextColor = Color.parseColor("#FDE68A"),
                            primaryBgColor = Color.parseColor("#F59E0B"),
                            primaryTextColor = Color.parseColor("#0A1F15")
                        )
                        MODE_CUSTOM_WIRD -> CardTheme(
                            bgColor = Color.parseColor("#EB0D2229"),
                            strokeColor = Color.TRANSPARENT,
                            titleTextColor = Color.parseColor("#99F6E4"),
                            primaryBgColor = Color.parseColor("#0D9488"),
                            primaryTextColor = Color.WHITE
                        )
                        MODE_MORNING_ADHKAR -> CardTheme(
                            bgColor = Color.parseColor("#EB162218"),
                            strokeColor = Color.TRANSPARENT,
                            titleTextColor = Color.parseColor("#FDE68A"),
                            primaryBgColor = Color.parseColor("#D97706"),
                            primaryTextColor = Color.WHITE
                        )
                        MODE_EVENING_ADHKAR -> CardTheme(
                            bgColor = Color.parseColor("#EB19142B"),
                            strokeColor = Color.TRANSPARENT,
                            titleTextColor = Color.parseColor("#DDD6FE"),
                            primaryBgColor = Color.parseColor("#7C3AED"),
                            primaryTextColor = Color.WHITE
                        )
                        else -> CardTheme( // MODE_DHIKR
                            bgColor = Color.parseColor("#EB0E1E17"),
                            strokeColor = Color.TRANSPARENT,
                            titleTextColor = Color.parseColor("#D1FAE5"),
                            primaryBgColor = Color.parseColor("#10B981"),
                            primaryTextColor = Color.WHITE
                        )
                    }

                    val root = LinearLayout(appCtx).apply {
                        orientation = LinearLayout.VERTICAL
                        setPadding(dp(14f), dp(11f), dp(14f), dp(12f))
                        layoutDirection = View.LAYOUT_DIRECTION_RTL
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                            elevation = dp(8f).toFloat()
                        }

                        val bg = GradientDrawable().apply {
                            setColor(theme.bgColor)
                            cornerRadius = dp(18f).toFloat()
                        }
                        background = bg
                    }

                    // 1. Compact Header row: Title + minimal Close Button (no icon clutter, no outline)
                    val headerRow = LinearLayout(appCtx).apply {
                        orientation = LinearLayout.HORIZONTAL
                        gravity = Gravity.CENTER_VERTICAL
                        layoutParams = LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.MATCH_PARENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        )
                    }

                    val titleView = TextView(appCtx).apply {
                        text = reminder.headerTitle
                        setTextColor(Color.parseColor("#CBD5E1"))
                        textSize = 11.5f
                        typeface = Typeface.DEFAULT_BOLD
                        layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
                    }

                    val closeBtn = TextView(appCtx).apply {
                        text = "✕"
                        setTextColor(Color.parseColor("#94A3B8"))
                        textSize = 12f
                        gravity = Gravity.CENTER
                        typeface = Typeface.DEFAULT_BOLD
                        val btnSize = dp(22f)
                        layoutParams = LinearLayout.LayoutParams(btnSize, btnSize)
                        background = GradientDrawable().apply {
                            shape = GradientDrawable.OVAL
                            setColor(Color.parseColor("#1AFFFFFF"))
                        }
                        setOnClickListener { dismissOverlay(appCtx) }
                    }

                    headerRow.addView(titleView)
                    headerRow.addView(closeBtn)
                    root.addView(headerRow)

                    // 2. Concise Title
                    val quoteTitle = TextView(appCtx).apply {
                        text = reminder.title
                        setTextColor(theme.titleTextColor)
                        textSize = 14f
                        typeface = Typeface.DEFAULT_BOLD
                        gravity = Gravity.CENTER
                        setPadding(0, dp(6f), 0, dp(2f))
                    }
                    root.addView(quoteTitle)

                    // 3. Concise Body
                    val bodyView = TextView(appCtx).apply {
                        text = reminder.message
                        setTextColor(Color.parseColor("#E2E8F0"))
                        textSize = 11.5f
                        gravity = Gravity.CENTER
                        setLineSpacing(dp(2f).toFloat(), 1.2f)
                        setPadding(dp(4f), 0, dp(4f), dp(10f))
                    }
                    root.addView(bodyView)

                    // 4. Compact Action Buttons Row (No outlines!)
                    val buttonRow = LinearLayout(appCtx).apply {
                        orientation = LinearLayout.HORIZONTAL
                        gravity = Gravity.CENTER
                        layoutParams = LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.MATCH_PARENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        )
                    }

                    val primaryBtn = TextView(appCtx).apply {
                        text = reminder.primaryActionText
                        gravity = Gravity.CENTER
                        textSize = 11.5f
                        typeface = Typeface.DEFAULT_BOLD
                        setTextColor(theme.primaryTextColor)
                        background = GradientDrawable().apply {
                            setColor(theme.primaryBgColor)
                            cornerRadius = dp(12f).toFloat()
                        }
                        setPadding(dp(14f), dp(7f), dp(14f), dp(7f))

                        val params = LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.WRAP_CONTENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        ).apply {
                            marginEnd = dp(8f)
                        }
                        layoutParams = params

                        setOnClickListener {
                            dismissOverlay(appCtx)
                            WirdAlarmReceiver.stopAlarm(appCtx)
                            if (reminder.primaryActionText.contains("إغلاق الهاتف")) {
                                val todayStr = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
                                appCtx.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                                    .edit().putString("sleep_block_confirmed_date", todayStr).apply()
                                SleepWirdAlarmReceiver.cancelSleepReminder(appCtx)
                                try {
                                    val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                                        addCategory(Intent.CATEGORY_HOME)
                                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                                    }
                                    appCtx.startActivity(homeIntent)
                                } catch (_: Exception) {}
                            } else if (reminder.primaryActionText.contains("أذكار النوم")) {
                                SleepWirdAlarmReceiver.cancelSleepReminder(appCtx)
                                val openIntent = Intent(appCtx, MainActivity::class.java).apply {
                                    action = Intent.ACTION_VIEW
                                    data = android.net.Uri.parse("wird://open_sleep_adhkar")
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                                }
                                appCtx.startActivity(openIntent)
                            } else if (reminder.mode == MODE_MORNING_ADHKAR || reminder.primaryActionText.contains("أذكار الصباح")) {
                                WirdAlarmReceiver.markAdhkarCompleted(appCtx, "sabah")
                                val openIntent = Intent(appCtx, MainActivity::class.java).apply {
                                    action = Intent.ACTION_VIEW
                                    data = android.net.Uri.parse("wird://open_sabah_adhkar?mark_done=1")
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                                }
                                appCtx.startActivity(openIntent)
                            } else if (reminder.mode == MODE_EVENING_ADHKAR || reminder.primaryActionText.contains("أذكار المساء")) {
                                WirdAlarmReceiver.markAdhkarCompleted(appCtx, "masaa")
                                val openIntent = Intent(appCtx, MainActivity::class.java).apply {
                                    action = Intent.ACTION_VIEW
                                    data = android.net.Uri.parse("wird://open_masaa_adhkar?mark_done=1")
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                                }
                                appCtx.startActivity(openIntent)
                            } else if (reminder.primaryActionText.contains("فتح") || reminder.mode == MODE_QURAN) {
                                val openIntent = Intent(appCtx, MainActivity::class.java).apply {
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                                }
                                appCtx.startActivity(openIntent)
                            }
                        }
                    }

                    val secondaryBtn = TextView(appCtx).apply {
                        text = reminder.secondaryActionText
                        gravity = Gravity.CENTER
                        textSize = 11.5f
                        setTextColor(Color.parseColor("#E2E8F0"))
                        background = GradientDrawable().apply {
                            setColor(Color.parseColor("#1FFFFFFF"))
                            cornerRadius = dp(12f).toFloat()
                        }
                        setPadding(dp(12f), dp(7f), dp(12f), dp(7f))

                        setOnClickListener {
                            dismissOverlay(appCtx)
                            WirdAlarmReceiver.stopAlarm(appCtx)
                            if (reminder.mode == MODE_MORNING_ADHKAR && reminder.secondaryActionText.contains("قرأت")) {
                                WirdAlarmReceiver.markAdhkarCompleted(appCtx, "sabah")
                            } else if (reminder.mode == MODE_EVENING_ADHKAR && reminder.secondaryActionText.contains("قرأت")) {
                                WirdAlarmReceiver.markAdhkarCompleted(appCtx, "masaa")
                            } else if (reminder.secondaryActionText.contains("إغلاق الهاتف")) {
                                val todayStr = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
                                appCtx.getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
                                    .edit().putString("sleep_block_confirmed_date", todayStr).apply()
                                SleepWirdAlarmReceiver.cancelSleepReminder(appCtx)
                                try {
                                    val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                                        addCategory(Intent.CATEGORY_HOME)
                                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                                    }
                                    appCtx.startActivity(homeIntent)
                                } catch (_: Exception) {}
                            } else if (reminder.secondaryActionText.contains("أذكار النوم")) {
                                SleepWirdAlarmReceiver.cancelSleepReminder(appCtx)
                                val openIntent = Intent(appCtx, MainActivity::class.java).apply {
                                    action = Intent.ACTION_VIEW
                                    data = android.net.Uri.parse("wird://open_sleep_adhkar")
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                                }
                                appCtx.startActivity(openIntent)
                            } else if (reminder.secondaryActionText.contains("فتح") || reminder.secondaryActionText.contains("الكهف")) {
                                val openIntent = Intent(appCtx, MainActivity::class.java).apply {
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                                }
                                appCtx.startActivity(openIntent)
                            }
                        }
                    }

                    buttonRow.addView(primaryBtn)
                    buttonRow.addView(secondaryBtn)
                    root.addView(buttonRow)

                    val screenWidth = appCtx.resources.displayMetrics.widthPixels
                    val overlayWidth = (screenWidth * 0.90).toInt()

                    val layoutParams = WindowManager.LayoutParams(
                        overlayWidth,
                        WindowManager.LayoutParams.WRAP_CONTENT,
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                        else
                            @Suppress("DEPRECATION")
                            WindowManager.LayoutParams.TYPE_PHONE,
                        WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                                WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH,
                        PixelFormat.TRANSLUCENT
                    ).apply {
                        gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
                        x = 0
                        y = dp(24f)
                    }

                    windowManager.addView(root, layoutParams)
                    currentOverlayView = root

                    // Auto dismiss after 10 seconds
                    overlayHandler.removeCallbacksAndMessages(null)
                    overlayHandler.postDelayed({
                        dismissOverlayImmediate(appCtx)
                    }, 10000)

                } catch (e: Exception) {
                    e.printStackTrace()
                }
            }
        }

        private fun dismissOverlayImmediate(appCtx: Context) {
            try {
                if (currentOverlayView != null) {
                    val windowManager = appCtx.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
                    windowManager?.removeViewImmediate(currentOverlayView)
                    currentOverlayView = null
                }
            } catch (_: Exception) {
                currentOverlayView = null
            }
        }

        fun dismissOverlay(context: Context) {
            val appCtx = context.applicationContext
            if (Looper.myLooper() == Looper.getMainLooper()) {
                dismissOverlayImmediate(appCtx)
            } else {
                overlayHandler.post { dismissOverlayImmediate(appCtx) }
            }
        }

        fun createChannels(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return

                // 1. Silent ongoing Foreground Service channel
                val serviceChannel = NotificationChannel(
                    CHANNEL_SERVICE_ID,
                    "خدمة حارس الورد المستمرة",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "تنبيه هادئ يضمن بقاء حارس الوقت نشطاً في الخلفية"
                    setShowBadge(false)
                }
                notificationManager.createNotificationChannel(serviceChannel)

                // 2. High priority alert channel (silent channel, audio handled cleanly by player)
                val alertChannel = NotificationChannel(
                    CHANNEL_ALERT_ID,
                    "تنبيهات حارس السوشيال ميديا",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "تنبيهات فورية تذكر بالله وتلاوة الورد عند فتح تطبيقات السوشيال ميديا"
                    enableVibration(false) // Vibrate handled cleanly by Vibrator
                    setSound(null, null)  // Prevents Android from playing a second conflicting sound
                    setShowBadge(true)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                notificationManager.createNotificationChannel(alertChannel)
            }
        }
    }

    private var monitorThread: HandlerThread? = null
    private var monitorHandler: Handler? = null
    @Volatile
    private var isScreenInteractive: Boolean = true
    private var screenStateReceiver: BroadcastReceiver? = null
    private var lastAlertedPackage: String? = null
    private var lastAlertTime: Long = 0
    private var lastPeriodicSocialAlertTime: Long = 0
    private var lastKnownForegroundPkg: String? = null
    private var lastFridayHourlyReminderTime: Long = 0
    private var usageStatsManager: UsageStatsManager? = null

    // Cached parsed JSON arrays to avoid re-parsing every 1.5s on unchanged prefs
    private var cachedPrayerWindowsRaw: String? = null
    private var cachedPrayerWindowsJson: org.json.JSONArray? = null
    private var cachedWirdWindowsRaw: String? = null
    private var cachedWirdWindowsJson: org.json.JSONArray? = null

    private fun getCachedPrayerWindows(prefs: android.content.SharedPreferences): org.json.JSONArray? {
        var jsonString = prefs.getString("prayer_windows_json", null)
        if (jsonString.isNullOrEmpty() || jsonString == "[]") {
            try {
                val flutterPrefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                jsonString = flutterPrefs.getString("flutter.cached_prayer_windows_json", null)
            } catch (_: Exception) {}
        }
        if (jsonString.isNullOrEmpty() || jsonString == "[]") {
            cachedPrayerWindowsRaw = null
            cachedPrayerWindowsJson = null
            return null
        }
        if (jsonString == cachedPrayerWindowsRaw && cachedPrayerWindowsJson != null) {
            return cachedPrayerWindowsJson
        }
        return try {
            val parsed = org.json.JSONArray(jsonString)
            cachedPrayerWindowsRaw = jsonString
            cachedPrayerWindowsJson = parsed
            parsed
        } catch (_: Exception) {
            null
        }
    }

    private fun getCachedWirdWindows(prefs: android.content.SharedPreferences): org.json.JSONArray? {
        val jsonString = prefs.getString("wird_windows_json", null)
        if (jsonString.isNullOrEmpty() || jsonString == "[]") {
            cachedWirdWindowsRaw = null
            cachedWirdWindowsJson = null
            return null
        }
        if (jsonString == cachedWirdWindowsRaw && cachedWirdWindowsJson != null) {
            return cachedWirdWindowsJson
        }
        return try {
            val parsed = org.json.JSONArray(jsonString)
            cachedWirdWindowsRaw = jsonString
            cachedWirdWindowsJson = parsed
            parsed
        } catch (_: Exception) {
            null
        }
    }

    private val checkRunnable = object : Runnable {
        override fun run() {
            if (!isRunning || !isScreenInteractive) return
            try {
                checkFridayHourlySalawat()
                checkMorningEveningAdhkar()
                checkNightlySleepReminder()
                checkForegroundApp()
            } catch (e: Exception) {
                e.printStackTrace()
            }
            if (isRunning && isScreenInteractive) {
                monitorHandler?.postDelayed(this, 1500)
            }
        }
    }

    private fun checkMorningEveningAdhkar() {
        val pm = getSystemService(Context.POWER_SERVICE) as? android.os.PowerManager
        val km = getSystemService(Context.KEYGUARD_SERVICE) as? android.app.KeyguardManager
        val isPhoneActiveAndUnlocked = (pm?.isInteractive == true) && (km?.isKeyguardLocked == false)
        if (!isPhoneActiveAndUnlocked) return

        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
        val calendar = java.util.Calendar.getInstance()
        val nowMin = calendar.get(java.util.Calendar.HOUR_OF_DAY) * 60 + calendar.get(java.util.Calendar.MINUTE)
        val todayStr = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(calendar.time)

        var fajrMin = 5 * 60
        var asrMin = 15 * 60 + 30
        val array = getCachedPrayerWindows(prefs)
        if (array != null) {
            try {
                for (i in 0 until array.length()) {
                    val obj = array.getJSONObject(i)
                    val name = obj.optString("name", "")
                    val hour = obj.optInt("hour", -1)
                    val minute = obj.optInt("minute", -1)
                    if (hour in 0..23 && minute in 0..59) {
                        val m = hour * 60 + minute
                        if (name.contains("الفجر")) fajrMin = m
                        if (name.contains("العصر")) asrMin = m
                    }
                }
            } catch (_: Exception) {}
        }

        // 1. Morning Adhkar: From Fajr until before Asr, on first phone unlock of the day
        val flutterPrefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        if (nowMin in fajrMin until asrMin) {
            val sentDate = prefs.getString("morning_adhkar_sent_date", "")
            val alreadyDone = flutterPrefs.getBoolean("flutter.morning_adhkar_done_$todayStr", false)
            if (sentDate != todayStr && !alreadyDone) {
                prefs.edit().putString("morning_adhkar_sent_date", todayStr).apply()
                val morningReminder = buildAdhkarReminder(isSabah = true)
                showAlertNotification(
                    context = this,
                    title = morningReminder.title,
                    message = morningReminder.message,
                    mode = MODE_MORNING_ADHKAR,
                    preferredSound = morningReminder.defaultSound,
                    headerTitle = morningReminder.headerTitle
                )
                showMindfulOverlay(this, morningReminder)
            }
        }
        // 2. Evening Adhkar: From Asr until 11:00 PM, once per day when using the phone
        else if (nowMin in asrMin until (23 * 60)) {
            val sentDate = prefs.getString("evening_adhkar_sent_date", "")
            val alreadyDone = flutterPrefs.getBoolean("flutter.evening_adhkar_done_$todayStr", false)
            if (sentDate != todayStr && !alreadyDone) {
                prefs.edit().putString("evening_adhkar_sent_date", todayStr).apply()
                val eveningReminder = buildAdhkarReminder(isSabah = false)
                showAlertNotification(
                    context = this,
                    title = eveningReminder.title,
                    message = eveningReminder.message,
                    mode = MODE_EVENING_ADHKAR,
                    preferredSound = eveningReminder.defaultSound,
                    headerTitle = eveningReminder.headerTitle
                )
                showMindfulOverlay(this, eveningReminder)
            }
        }
    }

    private fun hasActiveSleepWird(prefs: android.content.SharedPreferences): Boolean {
        val array = getCachedWirdWindows(prefs) ?: return false
        try {
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val type = obj.optString("type", "")
                val title = obj.optString("title", "")
                if (type == "sleep" || title.contains("نوم") || title.contains("النوم")) {
                    return true
                }
            }
        } catch (_: Exception) {}
        return false
    }

    private fun checkNightlySleepReminder() {
        val pm = getSystemService(Context.POWER_SERVICE) as? android.os.PowerManager
        val km = getSystemService(Context.KEYGUARD_SERVICE) as? android.app.KeyguardManager
        val isPhoneActiveAndUnlocked = (pm?.isInteractive == true) && (km?.isKeyguardLocked == false)
        if (!isPhoneActiveAndUnlocked) return

        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
        if (hasActiveSleepWird(prefs)) return

        val calendar = java.util.Calendar.getInstance()
        val nowMin = calendar.get(java.util.Calendar.HOUR_OF_DAY) * 60 + calendar.get(java.util.Calendar.MINUTE)
        if (nowMin !in (22 * 60)..(23 * 60 + 30)) return

        val todayStr = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(calendar.time)
        val sentDate = prefs.getString("sleep_nightly_reminder_sent_date", "")
        if (sentDate == todayStr) return

        prefs.edit().putString("sleep_nightly_reminder_sent_date", todayStr).apply()
        val sleepReminder = ContextualReminder(
            title = "﴿ وَجَعَلْنَا نَوْمَكُمْ سُبَاتًا ﴾ 🌙",
            message = "الساعة العاشرة مساءً.. حان وقت السكينة وأذكار النوم لتستيقظ لصلاة الفجر بنشاط وبركة 🛌✨",
            mode = MODE_SLEEP,
            defaultSound = "quran_subata",
            iconEmoji = "🌙",
            headerTitle = "وِرْد • أذكار النوم والسكينة 🌙",
            primaryActionText = "أذكار النوم 📿",
            secondaryActionText = "إغلاق الهاتف للنوم 🛌"
        )
        showAlertNotification(
            context = this,
            title = sleepReminder.title,
            message = sleepReminder.message,
            mode = MODE_SLEEP,
            preferredSound = sleepReminder.defaultSound,
            headerTitle = sleepReminder.headerTitle
        )
        showMindfulOverlay(this, sleepReminder)
    }

    private fun checkFridayHourlySalawat() {
        val calendar = java.util.Calendar.getInstance()
        val isFriday = (calendar.get(java.util.Calendar.DAY_OF_WEEK) == java.util.Calendar.FRIDAY)
        if (!isFriday) return

        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)
        val now = System.currentTimeMillis()
        val oneHourMs = 60 * 60 * 1000L

        if (lastFridayHourlyReminderTime == 0L) {
            lastFridayHourlyReminderTime = prefs.getLong("last_friday_hourly_reminder", 0L)
            if (lastFridayHourlyReminderTime == 0L) {
                lastFridayHourlyReminderTime = now
                prefs.edit().putLong("last_friday_hourly_reminder", now).apply()
                return
            }
        }

        if (now - lastFridayHourlyReminderTime >= oneHourMs) {
            lastFridayHourlyReminderTime = now
            prefs.edit().putLong("last_friday_hourly_reminder", now).apply()

            val fridayReminder = FRIDAY_REMINDERS[fridayIndex++ % FRIDAY_REMINDERS.size]
            showAlertNotification(
                context = this,
                title = fridayReminder.title,
                message = fridayReminder.message,
                mode = MODE_FRIDAY,
                preferredSound = "sle_ai_mohmed",
                headerTitle = fridayReminder.headerTitle
            )
            showMindfulOverlay(this, fridayReminder)
        }
    }

    override fun onCreate() {
        super.onCreate()
        createChannels(this)
        usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager

        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
        isScreenInteractive = pm?.isInteractive ?: true

        val thread = HandlerThread("WirdGuardMonitor").apply { start() }
        monitorThread = thread
        monitorHandler = Handler(thread.looper)

        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                when (intent?.action) {
                    Intent.ACTION_SCREEN_OFF -> {
                        isScreenInteractive = false
                        monitorHandler?.removeCallbacks(checkRunnable)
                    }
                    Intent.ACTION_SCREEN_ON, Intent.ACTION_USER_PRESENT -> {
                        isScreenInteractive = true
                        if (isRunning) {
                            monitorHandler?.removeCallbacks(checkRunnable)
                            monitorHandler?.post(checkRunnable)
                        }
                    }
                }
            }
        }
        screenStateReceiver = receiver
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_USER_PRESENT)
        }
        ContextCompat.registerReceiver(this, receiver, filter, ContextCompat.RECEIVER_NOT_EXPORTED)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        isRunning = true

        val notification = buildForegroundNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                SERVICE_NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(SERVICE_NOTIFICATION_ID, notification)
        }

        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
        isScreenInteractive = pm?.isInteractive ?: true

        monitorHandler?.removeCallbacks(checkRunnable)
        if (isScreenInteractive) {
            monitorHandler?.post(checkRunnable)
        }

        return START_STICKY
    }

    override fun onDestroy() {
        isRunning = false
        stopAlertAudio()
        monitorHandler?.removeCallbacks(checkRunnable)
        monitorThread?.quitSafely()
        monitorThread = null
        monitorHandler = null
        screenStateReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: Exception) {}
        }
        screenStateReceiver = null
        dismissOverlay(this)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun buildForegroundNotification(): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            SERVICE_NOTIFICATION_ID,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        )

        return NotificationCompat.Builder(this, CHANNEL_SERVICE_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("وِرد • حارس الوقت والورد 🌿")
            .setContentText("حارس السوشيال ميديا نشط لتذكيرك بالله وبوردك اليومي")
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .setContentIntent(pendingIntent)
            .setColor(Color.parseColor("#083B29"))
            .build()
    }

    private fun checkForegroundApp() {
        val manager = usageStatsManager ?: return
        val now = System.currentTimeMillis()

        var currentPkg: String? = null
        var latestEventTime: Long = 0
        var latestPausedPkg: String? = null
        var latestPausedTime: Long = 0

        // Look at events in the last 6 seconds
        val events = manager.queryEvents(now - 6000, now)
        val event = UsageEvents.Event()

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType == UsageEvents.Event.ACTIVITY_RESUMED ||
                event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND
            ) {
                if (event.timeStamp > latestEventTime) {
                    latestEventTime = event.timeStamp
                    currentPkg = event.packageName
                }
            } else if (event.eventType == UsageEvents.Event.ACTIVITY_PAUSED ||
                event.eventType == UsageEvents.Event.ACTIVITY_STOPPED ||
                event.eventType == UsageEvents.Event.MOVE_TO_BACKGROUND
            ) {
                if (event.timeStamp > latestPausedTime) {
                    latestPausedTime = event.timeStamp
                    latestPausedPkg = event.packageName
                }
            }
        }

        if (currentPkg != null) {
            if (latestPausedTime > latestEventTime && latestPausedPkg == currentPkg) {
                lastKnownForegroundPkg = null
                currentPkg = null
            } else {
                lastKnownForegroundPkg = currentPkg
            }
        } else {
            if (latestPausedPkg != null && latestPausedPkg == lastKnownForegroundPkg) {
                lastKnownForegroundPkg = null
            }
            currentPkg = lastKnownForegroundPkg
        }

        if (currentPkg == null) return

        // If inside our own app, do nothing
        if (currentPkg == packageName) {
            return
        }

        val prefs = getSharedPreferences("wird_native_prefs", Context.MODE_PRIVATE)

        // 0. Check Temptation Apps (Hard Block 24/7 for apps classified by user as adult/temptation sources)
        val temptationPkgs = prefs.getStringSet("temptation_packages", emptySet()) ?: emptySet()
        val isTemptation = temptationPkgs.contains(currentPkg) ||
                (temptationPkgs.contains("com.twitter.android") && (currentPkg == "com.twitter.android.lite" || currentPkg.contains("twitter")))
        if (isTemptation) {
            val timeSinceLastAlert = now - lastAlertTime
            if (currentPkg != lastAlertedPackage || timeSinceLastAlert > 4000) {
                lastAlertedPackage = currentPkg
                lastAlertTime = now

                try {
                    val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_HOME)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    startActivity(homeIntent)
                } catch (e: Exception) {
                    e.printStackTrace()
                }

                try {
                    com.wird.app.wird_app.protection.SpiritualInterruptionActivity.launch(
                        this,
                        "تطبيق ضمن قائمة الحماية والتصفح الآمن 🛡️ ($currentPkg)",
                        com.wird.app.wird_app.protection.SpiritualInterruptionActivity.MODE_TEMPTATION
                    )
                } catch (e: Exception) {
                    e.printStackTrace()
                }

                showAlertNotification(
                    this,
                    "تطبيق محظور بالكامل 🛡️",
                    "هذا التطبيق مصنف ضمن أبواب الفتن التي اخترت إغلاقها لوجه الله 🌿✨"
                )
            }
            return
        }

        // If foreground app is in our social media targets
        val customSocial = prefs.getStringSet("custom_social_packages", emptySet<String>()) ?: emptySet<String>()
        if (SOCIAL_PACKAGES.contains(currentPkg) || customSocial.contains(currentPkg)) {
            val blockDuringPrayer = prefs.getBoolean("block_social_during_prayer", true)
            val prayerCheck = checkIsCurrentlyPrayerTime(prefs)

            if (prayerCheck.first && blockDuringPrayer) {
                // --- CASE 1: DURING PRAYER TIME -> HARD BLOCK SOCIAL MEDIA! ---
                val prayerName = prayerCheck.second ?: "الصلاة المفروضة"
                val timeSinceLastAlert = now - lastAlertTime

                if (currentPkg != lastAlertedPackage || timeSinceLastAlert > 4000) {
                    lastAlertedPackage = currentPkg
                    lastAlertTime = now

                    // 1. Immediately return user to home screen to close social media
                    try {
                        val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                            addCategory(Intent.CATEGORY_HOME)
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        startActivity(homeIntent)
                    } catch (e: Exception) {
                        e.printStackTrace()
                    }

                    // 2. Launch Spiritual Interruption Activity
                    try {
                        com.wird.app.wird_app.protection.SpiritualInterruptionActivity.launch(
                            this,
                            "موعد: $prayerName 🕌 (السوشيال ميديا محظورة وقت الصلاة)",
                            com.wird.app.wird_app.protection.SpiritualInterruptionActivity.MODE_PRAYER
                        )
                    } catch (e: Exception) {
                        e.printStackTrace()
                    }

                    // 3. Show Heads-up Alert Notification & Contextual Overlay
                    val prayerReminder = ContextualReminder(
                        title = "﴿ إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا ﴾ 🕌",
                        message = "حان الآن موعد: $prayerName 🕌\nالسوشيال ميديا محظورة وقت الصلاة.. أجب نداء ربك وتوضأ وصلِّ 🤲✨",
                        mode = MODE_PRAYER,
                        defaultSound = "tone_gentle",
                        iconEmoji = "🕌",
                        headerTitle = "وِرْد • حيّ على الصلاة",
                        primaryActionText = "الذهاب للوضوء والصلاة 🕌",
                        secondaryActionText = "إغلاق ✕"
                    )
                    showAlertNotification(
                        context = this,
                        title = prayerReminder.title,
                        message = prayerReminder.message,
                        mode = MODE_PRAYER,
                        preferredSound = "tone_gentle",
                        headerTitle = prayerReminder.headerTitle
                    )
                    showMindfulOverlay(this, prayerReminder)
                }
                return
            }

            val blockDuringWird = prefs.getBoolean("block_social_during_wird", true)
            val wirdCheck = checkIsCurrentlyWirdTime(prefs)

            if (wirdCheck.first && blockDuringWird) {
                // --- CASE 2: DURING WIRD TIME -> HARD BLOCK SOCIAL MEDIA! ---
                val wirdTitle = wirdCheck.second ?: "الورد المقرر"
                val wirdType = wirdCheck.third ?: "quran"
                val targetMode = if (wirdType == "sleep" || wirdTitle.contains("نوم") || wirdTitle.contains("النوم")) {
                    com.wird.app.wird_app.protection.SpiritualInterruptionActivity.MODE_SLEEP
                } else {
                    com.wird.app.wird_app.protection.SpiritualInterruptionActivity.MODE_QURAN
                }
                val timeSinceLastAlert = now - lastAlertTime

                if (currentPkg != lastAlertedPackage || timeSinceLastAlert > 4000) {
                    lastAlertedPackage = currentPkg
                    lastAlertTime = now

                    // 1. Immediately return user to home screen to close social media
                    try {
                        val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                            addCategory(Intent.CATEGORY_HOME)
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        startActivity(homeIntent)
                    } catch (e: Exception) {
                        e.printStackTrace()
                    }

                    // 2. Launch Spiritual Interruption Activity
                    try {
                        com.wird.app.wird_app.protection.SpiritualInterruptionActivity.launch(
                            this,
                            "موعد: $wirdTitle",
                            targetMode
                        )
                    } catch (e: Exception) {
                        e.printStackTrace()
                    }

                    // 3. Show Heads-up Alert Notification & Contextual Overlay
                    val isSleep = (targetMode == com.wird.app.wird_app.protection.SpiritualInterruptionActivity.MODE_SLEEP)
                    val wirdReminder = if (isSleep) {
                        ContextualReminder(
                            title = "﴿ وَجَعَلْنَا نَوْمَكُمْ سُبَاتًا ﴾",
                            message = "حان موعد $wirdTitle لتنعم براحة ونوم صحي وتستيقظ لصلاة الفجر بنشاط.",
                            mode = MODE_SLEEP,
                            defaultSound = "quran_subata",
                            iconEmoji = "",
                            headerTitle = "وِرْد • $wirdTitle",
                            primaryActionText = "إغلاق الهاتف",
                            secondaryActionText = "أذكار النوم"
                        )
                    } else if (wirdType == "quran") {
                        ContextualReminder(
                            title = "﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾",
                            message = "حان وقت وردك: $wirdTitle.. أقبل على كتاب الله واغتنم وقتك.",
                            mode = MODE_QURAN,
                            defaultSound = "quran_tatmain",
                            iconEmoji = "",
                            headerTitle = "وِرْد • $wirdTitle",
                            primaryActionText = "افتح الورد",
                            secondaryActionText = "ذكرت الله"
                        )
                    } else {
                        ContextualReminder(
                            title = "حان موعد: $wirdTitle",
                            message = "تطبيقات السوشيال ميديا محظورة الآن لإتمام وردك في وقته.",
                            mode = MODE_CUSTOM_WIRD,
                            defaultSound = "tone_gentle",
                            iconEmoji = "",
                            headerTitle = "وِرْد • $wirdTitle",
                            primaryActionText = "افتح الورد",
                            secondaryActionText = "إغلاق"
                        )
                    }

                    showAlertNotification(
                        context = this,
                        title = wirdReminder.title,
                        message = wirdReminder.message,
                        mode = targetMode,
                        preferredSound = wirdReminder.defaultSound,
                        headerTitle = wirdReminder.headerTitle
                    )
                    showMindfulOverlay(this, wirdReminder)
                }
                return
            }

            // --- CASE 2: OUTSIDE WIRD TIME -> PERIODIC MINDFUL REMINDER (CONFIGURABLE: 1 to 40 MINS) ---
            val reminderIntervalMinutes = prefs.getInt("social_reminder_interval_minutes", 15).coerceIn(1, 40)
            val cooldownMs = reminderIntervalMinutes * 60 * 1000L

            if (lastPeriodicSocialAlertTime == 0L) {
                lastPeriodicSocialAlertTime = now
            }

            val timeSinceLastPeriodic = now - lastPeriodicSocialAlertTime
            if (timeSinceLastPeriodic >= cooldownMs) {
                lastPeriodicSocialAlertTime = now

                val reminder = getAppropriateReminder()

                // Trigger Heads-Up Notification + Overlay
                showAlertNotification(
                    context = this,
                    title = reminder.title,
                    message = reminder.message,
                    mode = reminder.mode,
                    preferredSound = reminder.defaultSound,
                    headerTitle = reminder.headerTitle
                )
                showMindfulOverlay(this, reminder)
            }
        }
    }

    private fun checkIsCurrentlyPrayerTime(prefs: android.content.SharedPreferences): Pair<Boolean, String?> {
        val array = getCachedPrayerWindows(prefs) ?: return Pair(false, null)

        val calendar = java.util.Calendar.getInstance()
        val nowMinuteOfDay = calendar.get(java.util.Calendar.HOUR_OF_DAY) * 60 + calendar.get(java.util.Calendar.MINUTE)

        try {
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
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return Pair(false, null)
    }

    private fun checkIsCurrentlyWirdTime(prefs: android.content.SharedPreferences): Triple<Boolean, String?, String?> {
        val array = getCachedWirdWindows(prefs) ?: return Triple(false, null, null)
        val calendar = java.util.Calendar.getInstance()
        val nowMinuteOfDay = calendar.get(java.util.Calendar.HOUR_OF_DAY) * 60 + calendar.get(java.util.Calendar.MINUTE)
        val todayStr = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())

        try {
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
                val title = obj.optString("title", "ورد النوم")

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
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return Triple(false, null, null)
    }
}
