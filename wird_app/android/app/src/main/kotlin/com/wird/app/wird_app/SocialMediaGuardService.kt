package com.wird.app.wird_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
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
import android.os.IBinder
import android.os.Looper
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
import java.util.Calendar

class SocialMediaGuardService : Service() {

    companion object {
        const val CHANNEL_SERVICE_ID = "wird_guard_service_channel"
        const val CHANNEL_ALERT_ID = "wird_social_guard_alert_v7"
        const val SERVICE_NOTIFICATION_ID = 8801
        const val ALERT_NOTIFICATION_ID = 8802

        var isRunning = false
            private set

        private val SOCIAL_PACKAGES = setOf(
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

        const val MODE_DHIKR = "dhikr"
        const val MODE_SLEEP = "sleep"
        const val MODE_PRAYER = "prayer"
        const val MODE_QURAN = "quran"
        const val MODE_FRIDAY = "friday"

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

        // 1. أذكار يوم الجمعة المبارك والصلاة على النبي ﷺ (الصوت المعتمد: yaaimsale)
        val FRIDAY_REMINDERS = listOf(
            ContextualReminder(
                title = "﴿ إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ﴾ 🌸",
                message = "يوم الجمعة المبارك.. أكثر من الصلاة والتسليم على الحبيب المصطفى ﷺ واغتنم ساعة الإجابة 🤍✨",
                mode = MODE_FRIDAY,
                defaultSound = "yaaimsale",
                iconEmoji = "🌸",
                headerTitle = "وِرْد • نفحات الجمعة المباركة 🌸",
                primaryActionText = "صلّيت على النبي ﷺ 🤲",
                secondaryActionText = "سورة الكهف 📖"
            ),
            ContextualReminder(
                title = "﴿ وَاذْكُر رَّبَّكَ إِذَا نَسِيتَ ﴾ 🌿",
                message = "نورٌ ما بين الجمعتين.. لا تنسَ قراءة سورة الكهف والإكثار من الصلاة على نبينا محمد ﷺ ✨",
                mode = MODE_FRIDAY,
                defaultSound = "yaaimsale",
                iconEmoji = "🌸",
                headerTitle = "وِرْد • الجمعة وسورة الكهف 🌸",
                primaryActionText = "قراءة سورة الكهف 📖",
                secondaryActionText = "صلّيت على النبي ﷺ 🤲"
            )
        )

        // 2. تذكير الليل وسكن البدن (بعد 9:30 م / قبل الفجر)
        val NIGHT_REMINDERS = listOf(
            ContextualReminder(
                title = "﴿ وَجَعَلْنَا نَوْمَكُمْ سُبَاتًا ﴾ 🌙",
                message = "سَكَنُ الليل وراحة البدن.. حان موعد نومك لتستيقظ لصلاة الفجر بنشاط وبركة 🛌✨",
                mode = MODE_SLEEP,
                defaultSound = "quran_subata",
                iconEmoji = "🌙",
                headerTitle = "وِرْد • سَكَنُ الليل والراحة 🌙",
                primaryActionText = "إغلاق الهاتف للنوم 🛌",
                secondaryActionText = "أذكار النوم 📿"
            ),
            ContextualReminder(
                title = "« بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي وَبِكَ أَرْفَعُهُ » 🌙",
                message = "أقبل على فراشك بطهارة وذكر، ودع عنك مشاغل الشاشات.. ليلة هادئة في حفظ الله 🤍",
                mode = MODE_SLEEP,
                defaultSound = "quran_subata",
                iconEmoji = "🌙",
                headerTitle = "وِرْد • أذكار النوم والسكينة 🌙",
                primaryActionText = "أذكار النوم 📿",
                secondaryActionText = "إغلاق الهاتف 🛌"
            ),
            ContextualReminder(
                title = "﴿ وَبِالْأَسْحَارِ هُمْ يَسْتَغْفِرُونَ ﴾ ✨",
                message = "نفحات السحر المباركة.. استغفر ربك واختم يومك بركعتين وأوتر قبل أن تنام 🤲",
                mode = MODE_SLEEP,
                defaultSound = "quran_subata",
                iconEmoji = "✨",
                headerTitle = "وِرْد • قيام الليل والاستغفار ✨",
                primaryActionText = "ركعتا الوتر 🤲",
                secondaryActionText = "أذكار النوم 📿"
            )
        )

        // 3. أذكار النهار المتنوعة (مشكّلة ومختلفة)
        val DAYTIME_REMINDERS = listOf(
            ContextualReminder(
                title = "﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾ 🌿",
                message = "دقائق في رحاب كلام الله وذكره خير من ساعات السوشيال ميديا.. افتح مصحفك واغتنم وقتك 🤍",
                mode = MODE_QURAN,
                defaultSound = "quran_tatmain",
                iconEmoji = "📖",
                headerTitle = "وِرْد • وقت الورد القرآني 📖",
                primaryActionText = "افتح المصحف والورد 📖",
                secondaryActionText = "ذكرت الله 🤲"
            ),
            ContextualReminder(
                title = "﴿ إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ﴾ 🌸",
                message = "اللهم صلِّ وسلِّم وبارك على نبينا محمد.. خذ لحظة وصلِّ على حبيبك المصطفى ﷺ ✨",
                mode = MODE_DHIKR,
                defaultSound = "yaaimsale",
                iconEmoji = "🌸",
                headerTitle = "وِرْد • الصلاة على النبي ﷺ 🌸",
                primaryActionText = "صلّيت على النبي ﷺ 🤲",
                secondaryActionText = "فتح الورد 📖"
            ),
            ContextualReminder(
                title = "﴿ وَاذْكُر رَّبَّكَ إِذَا نَسِيتَ ﴾ 🤍",
                message = "لا تجعل السوشيال ميديا تُنسيك ذكر خالقك.. رطّب لسانك الآن بدقيقة استغفار وتسبيح ✨",
                mode = MODE_DHIKR,
                defaultSound = "quran_wazkur",
                iconEmoji = "🌿",
                headerTitle = "وِرْد • تذكرة طيبة 🌿",
                primaryActionText = "سبّحت وذكرت الله 🤲",
                secondaryActionText = "فتح الورد 📖"
            ),
            ContextualReminder(
                title = "« سُبْحَانَ اللَّهِ وَبِحَمْدِهِ ، سُبْحَانَ اللَّهِ الْعَظِيمِ » 🕊️",
                message = "كلمتان خفيفتان على اللسان، ثقيلتان في الميزان، حبيبتان إلى الرحمن 🌿",
                mode = MODE_DHIKR,
                defaultSound = "quran_alhamdulillah",
                iconEmoji = "🤍",
                headerTitle = "وِرْد • تسبيح وذكر 🕊️",
                primaryActionText = "سبّحت وذكرت الله 🤲",
                secondaryActionText = "فتح الورد 📖"
            ),
            ContextualReminder(
                title = "﴿ أَلَمْ نَشْرَحْ لَكَ صَدْرَكَ ﴾ 🕊️",
                message = "إن مع العسر يسراً.. استعن بالله واغتنم وقتك فيما يقربك إلى الله ويسعد قلبك ✨",
                mode = MODE_DHIKR,
                defaultSound = "quran_inshirah",
                iconEmoji = "🕊️",
                headerTitle = "وِرْد • انشراح الصدر 🕊️",
                primaryActionText = "الحمد لله دائماً 🤲",
                secondaryActionText = "فتح الورد 📖"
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
            val hour = calendar.get(Calendar.HOUR_OF_DAY)
            val minute = calendar.get(Calendar.MINUTE)
            val isNightTime = (hour >= 21 && minute >= 30) || (hour >= 22) || (hour < 5)

            return when {
                isFriday -> FRIDAY_REMINDERS[fridayIndex++ % FRIDAY_REMINDERS.size]
                isNightTime -> NIGHT_REMINDERS[nightIndex++ % NIGHT_REMINDERS.size]
                else -> DAYTIME_REMINDERS[dayIndex++ % DAYTIME_REMINDERS.size]
            }
        }

        fun startService(context: Context) {
            val intent = Intent(context, SocialMediaGuardService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stopService(context: Context) {
            val intent = Intent(context, SocialMediaGuardService::class.java)
            context.stopService(intent)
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

            // 1. Play sound: contextual recitation (yaaimsale for Friday, quran_subata for night, etc.)
            try {
                val rawName = preferredSound ?: com.wird.app.wird_app.protection.SoundCatalog.getSoundForContext(context, mode)

                if (rawName != "system") {
                    val resId = context.resources.getIdentifier(rawName, "raw", context.packageName)
                    if (resId != 0) {
                        val mp = android.media.MediaPlayer.create(context, resId)
                        mp?.setOnCompletionListener { it.release() }
                        mp?.start()
                    }
                } else {
                    val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                    val ringtone = RingtoneManager.getRingtone(context, soundUri)
                    ringtone?.play()
                }
            } catch (e: Exception) {
                e.printStackTrace()
            }

            // 2. Trigger vibration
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

            // 3. Open Intent
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                ALERT_NOTIFICATION_ID,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            )

            // 4. Dismiss Intent
            val dismissIntent = Intent(context, WirdAlarmReceiver::class.java).apply {
                action = WirdAlarmReceiver.ACTION_DISMISS_ALARM
            }
            val dismissPendingIntent = PendingIntent.getBroadcast(
                context,
                ALERT_NOTIFICATION_ID + 5,
                dismissIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            )

            val displayHeader = headerTitle ?: when (mode) {
                MODE_SLEEP -> "وِرْد • سَكَنُ الليل والراحة 🌙"
                MODE_PRAYER -> "وِرْد • حيّ على الصلاة 🕌"
                MODE_QURAN -> "وِرْد • وقت الورد القرآني 📖"
                else -> "وِرْد • تذكرة طيبة 🌿"
            }

            val primaryActionLabel = when (mode) {
                MODE_SLEEP -> "🛌 إغلاق للنوم"
                MODE_PRAYER -> "🕌 الذهاب للصلاة"
                MODE_QURAN -> "📖 فتح المصحف"
                MODE_FRIDAY -> "🌸 الصلاة على النبي"
                else -> "🤲 ذكرت الله"
            }

            val accentColor = when (mode) {
                MODE_SLEEP -> Color.parseColor("#3F51B5")
                MODE_PRAYER -> Color.parseColor("#083B29")
                MODE_QURAN -> Color.parseColor("#064E3B")
                MODE_FRIDAY -> Color.parseColor("#8E24AA")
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
                .setDefaults(NotificationCompat.DEFAULT_ALL)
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
                    "✕ إغلاق",
                    dismissPendingIntent
                )

            notificationManager.notify(ALERT_NOTIFICATION_ID, builder.build())
        }

        fun showMindfulOverlay(context: Context, title: String, message: String, mode: String = MODE_DHIKR) {
            val reminder = ContextualReminder(
                title = title,
                message = message,
                mode = mode,
                defaultSound = "quran_wazkur",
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
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(context)) {
                return
            }

            overlayHandler.post {
                try {
                    dismissOverlay(context)

                    val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as? WindowManager ?: return@post
                    val density = context.resources.displayMetrics.density
                    fun dp(v: Float): Int = (v * density).toInt()

                    val theme = when (reminder.mode) {
                        MODE_SLEEP -> CardTheme(
                            bgColor = Color.parseColor("#F409152B"),
                            strokeColor = Color.parseColor("#38BDF8"),
                            titleTextColor = Color.parseColor("#BAE6FD"),
                            primaryBgColor = Color.parseColor("#2563EB"),
                            primaryTextColor = Color.WHITE
                        )
                        MODE_FRIDAY -> CardTheme(
                            bgColor = Color.parseColor("#F41E0F33"),
                            strokeColor = Color.parseColor("#C084FC"),
                            titleTextColor = Color.parseColor("#F472B6"),
                            primaryBgColor = Color.parseColor("#9333EA"),
                            primaryTextColor = Color.WHITE
                        )
                        MODE_PRAYER -> CardTheme(
                            bgColor = Color.parseColor("#F4072619"),
                            strokeColor = Color.parseColor("#34D399"),
                            titleTextColor = Color.parseColor("#FCD34D"),
                            primaryBgColor = Color.parseColor("#059669"),
                            primaryTextColor = Color.WHITE
                        )
                        MODE_QURAN -> CardTheme(
                            bgColor = Color.parseColor("#F40A281E"),
                            strokeColor = Color.parseColor("#FBBF24"),
                            titleTextColor = Color.parseColor("#FDE68A"),
                            primaryBgColor = Color.parseColor("#F59E0B"),
                            primaryTextColor = Color.parseColor("#0A281E")
                        )
                        else -> CardTheme( // MODE_DHIKR
                            bgColor = Color.parseColor("#F40D261C"),
                            strokeColor = Color.parseColor("#6EE7B7"),
                            titleTextColor = Color.parseColor("#A7F3D0"),
                            primaryBgColor = Color.parseColor("#10B981"),
                            primaryTextColor = Color.WHITE
                        )
                    }

                    val root = LinearLayout(context).apply {
                        orientation = LinearLayout.VERTICAL
                        setPadding(dp(18f), dp(14f), dp(18f), dp(14f))
                        layoutDirection = View.LAYOUT_DIRECTION_RTL

                        val bg = GradientDrawable().apply {
                            setColor(theme.bgColor)
                            cornerRadius = dp(22f).toFloat()
                            setStroke(dp(1.5f), theme.strokeColor)
                        }
                        background = bg
                    }

                    // 1. Header row: Clean Circular Badge + Title + Modern Close Button
                    val headerRow = LinearLayout(context).apply {
                        orientation = LinearLayout.HORIZONTAL
                        gravity = Gravity.CENTER_VERTICAL
                        layoutParams = LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.MATCH_PARENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        )
                    }

                    val iconBadge = TextView(context).apply {
                        text = reminder.iconEmoji
                        textSize = 15f
                        gravity = Gravity.CENTER
                        val badgeSize = dp(30f)
                        layoutParams = LinearLayout.LayoutParams(badgeSize, badgeSize).apply {
                            marginEnd = dp(10f)
                        }
                        background = GradientDrawable().apply {
                            shape = GradientDrawable.OVAL
                            setColor(Color.parseColor("#26FFFFFF"))
                        }
                    }

                    val titleView = TextView(context).apply {
                        text = reminder.headerTitle
                        setTextColor(Color.WHITE)
                        textSize = 13.5f
                        typeface = Typeface.DEFAULT_BOLD
                        layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
                    }

                    val closeBtn = TextView(context).apply {
                        text = "✕"
                        setTextColor(Color.parseColor("#CBD5E1"))
                        textSize = 13f
                        gravity = Gravity.CENTER
                        typeface = Typeface.DEFAULT_BOLD
                        val btnSize = dp(26f)
                        layoutParams = LinearLayout.LayoutParams(btnSize, btnSize)
                        background = GradientDrawable().apply {
                            shape = GradientDrawable.OVAL
                            setColor(Color.parseColor("#22FFFFFF"))
                        }
                        setOnClickListener { dismissOverlay(context) }
                    }

                    headerRow.addView(iconBadge)
                    headerRow.addView(titleView)
                    headerRow.addView(closeBtn)
                    root.addView(headerRow)

                    // 2. Ayat / Reminder Quote Title
                    val quoteTitle = TextView(context).apply {
                        text = reminder.title
                        setTextColor(theme.titleTextColor)
                        textSize = 15.5f
                        typeface = Typeface.DEFAULT_BOLD
                        gravity = Gravity.CENTER
                        setPadding(0, dp(10f), 0, dp(4f))
                    }
                    root.addView(quoteTitle)

                    // 3. Explanation Body
                    val bodyView = TextView(context).apply {
                        text = reminder.message
                        setTextColor(Color.parseColor("#E2E8F0"))
                        textSize = 12.5f
                        gravity = Gravity.CENTER
                        setLineSpacing(dp(3f).toFloat(), 1.25f)
                        setPadding(dp(6f), 0, dp(6f), dp(12f))
                    }
                    root.addView(bodyView)

                    // 4. Action Buttons Row (Pixel-perfect modern pill buttons)
                    val buttonRow = LinearLayout(context).apply {
                        orientation = LinearLayout.HORIZONTAL
                        gravity = Gravity.CENTER
                        layoutParams = LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.MATCH_PARENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        )
                    }

                    val primaryBtn = TextView(context).apply {
                        text = reminder.primaryActionText
                        gravity = Gravity.CENTER
                        textSize = 12.5f
                        typeface = Typeface.DEFAULT_BOLD
                        setTextColor(theme.primaryTextColor)
                        background = GradientDrawable().apply {
                            setColor(theme.primaryBgColor)
                            cornerRadius = dp(16f).toFloat()
                        }
                        setPadding(dp(16f), dp(9f), dp(16f), dp(9f))

                        val params = LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.WRAP_CONTENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        ).apply {
                            marginEnd = dp(10f)
                        }
                        layoutParams = params

                        setOnClickListener {
                            dismissOverlay(context)
                            if (reminder.primaryActionText.contains("فتح") || reminder.mode == MODE_QURAN) {
                                val openIntent = Intent(context, MainActivity::class.java).apply {
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                                }
                                context.startActivity(openIntent)
                            }
                        }
                    }

                    val secondaryBtn = TextView(context).apply {
                        text = reminder.secondaryActionText
                        gravity = Gravity.CENTER
                        textSize = 12f
                        setTextColor(Color.parseColor("#E2E8F0"))
                        background = GradientDrawable().apply {
                            setColor(Color.parseColor("#22FFFFFF"))
                            cornerRadius = dp(16f).toFloat()
                            setStroke(dp(1f), Color.parseColor("#33FFFFFF"))
                        }
                        setPadding(dp(14f), dp(9f), dp(14f), dp(9f))

                        setOnClickListener {
                            dismissOverlay(context)
                            if (reminder.secondaryActionText.contains("فتح") || reminder.secondaryActionText.contains("الكهف")) {
                                val openIntent = Intent(context, MainActivity::class.java).apply {
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                                }
                                context.startActivity(openIntent)
                            }
                        }
                    }

                    buttonRow.addView(primaryBtn)
                    buttonRow.addView(secondaryBtn)
                    root.addView(buttonRow)

                    val screenWidth = context.resources.displayMetrics.widthPixels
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
                        dismissOverlay(context)
                    }, 10000)

                } catch (e: Exception) {
                    e.printStackTrace()
                }
            }
        }

        fun dismissOverlay(context: Context) {
            try {
                if (currentOverlayView != null) {
                    val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
                    windowManager?.removeViewImmediate(currentOverlayView)
                    currentOverlayView = null
                }
            } catch (e: Exception) {
                currentOverlayView = null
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

    private val monitorHandler = Handler(Looper.getMainLooper())
    private var lastAlertedPackage: String? = null
    private var lastAlertTime: Long = 0
    private var lastFridayHourlyReminderTime: Long = 0
    private var usageStatsManager: UsageStatsManager? = null

    private val checkRunnable = object : Runnable {
        override fun run() {
            if (!isRunning) return
            try {
                checkFridayHourlySalawat()
                checkForegroundApp()
            } catch (e: Exception) {
                e.printStackTrace()
            }
            monitorHandler.postDelayed(this, 1500)
        }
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
                preferredSound = "yaaimsale",
                headerTitle = fridayReminder.headerTitle
            )
            showMindfulOverlay(this, fridayReminder)
        }
    }

    override fun onCreate() {
        super.onCreate()
        createChannels(this)
        usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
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

        monitorHandler.removeCallbacks(checkRunnable)
        monitorHandler.post(checkRunnable)

        return START_STICKY
    }

    override fun onDestroy() {
        isRunning = false
        monitorHandler.removeCallbacks(checkRunnable)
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

        // Look at events in the last 6 seconds
        val events = manager.queryEvents(now - 6000, now)
        val event = UsageEvents.Event()

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType == UsageEvents.Event.ACTIVITY_RESUMED ||
                event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND) {
                if (event.timeStamp > latestEventTime) {
                    latestEventTime = event.timeStamp
                    currentPkg = event.packageName
                }
            }
        }

        // Fallback: check queryUsageStats
        if (currentPkg == null) {
            val stats = manager.queryUsageStats(
                UsageStatsManager.INTERVAL_DAILY,
                now - 20000,
                now
            )
            if (!stats.isNullOrEmpty()) {
                currentPkg = stats.maxByOrNull { it.lastTimeUsed }?.packageName
            }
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
                        "تطبيق مصنف كباب فتنة ومحتوى مخل 🛡️ ($currentPkg)",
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
                        defaultSound = "quran_bismillah",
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
                        preferredSound = "quran_bismillah",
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
                            title = "﴿ وَجَعَلْنَا نَوْمَكُمْ سُبَاتًا ﴾ 🌙",
                            message = "حان موعد نومك لتنعم براحة ونوم صحي وعميق وتستيقظ لصلاة الفجر بنشاط وبركة 🛌✨",
                            mode = MODE_SLEEP,
                            defaultSound = "quran_subata",
                            iconEmoji = "🌙",
                            headerTitle = "وِرْد • سَكَنُ الليل وراحة البدن",
                            primaryActionText = "إغلاق الهاتف للنوم 🛌",
                            secondaryActionText = "أذكار النوم 📿"
                        )
                    } else {
                        ContextualReminder(
                            title = "﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾ 🌿",
                            message = "حان وقت وردك المبارك: $wirdTitle 📖\nأقبل على كتاب الله واغتنم وقتك فيما ينفعك في آخرتك ودنياك ✨",
                            mode = MODE_QURAN,
                            defaultSound = "quran_tatmain",
                            iconEmoji = "📖",
                            headerTitle = "وِرْد • وقت الورد المقرر",
                            primaryActionText = "افتح المصحف والورد 📖",
                            secondaryActionText = "ذكرت الله 🤲"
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

            // --- CASE 2: OUTSIDE WIRD TIME -> MINDFUL REMINDER (CONFIGURABLE: 1 to 40 MINS) ---
            val reminderIntervalMinutes = prefs.getInt("social_reminder_interval_minutes", 15).coerceIn(1, 40)
            val cooldownMs = reminderIntervalMinutes * 60 * 1000L

            val timeSinceLastAlert = now - lastAlertTime
            if (currentPkg != lastAlertedPackage || timeSinceLastAlert > cooldownMs) {
                lastAlertedPackage = currentPkg
                lastAlertTime = now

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
        } else {
            // Switched to home screen or another non-social app: allow re-trigger on return
            if (currentPkg != lastAlertedPackage) {
                lastAlertedPackage = null
            }
        }
    }

    private fun checkIsCurrentlyPrayerTime(prefs: android.content.SharedPreferences): Pair<Boolean, String?> {
        val jsonString = prefs.getString("prayer_windows_json", null) ?: return Pair(false, null)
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

                    if (nowMinuteOfDay in (startMinute - 2)..endMinute) {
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
        val jsonString = prefs.getString("wird_windows_json", null) ?: return Triple(false, null, null)
        val calendar = java.util.Calendar.getInstance()
        val nowMinuteOfDay = calendar.get(java.util.Calendar.HOUR_OF_DAY) * 60 + calendar.get(java.util.Calendar.MINUTE)

        try {
            val array = org.json.JSONArray(jsonString)
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val isCompleted = obj.optBoolean("isCompletedToday", false)
                if (isCompleted) continue

                val hour = obj.optInt("hour", -1)
                val minute = obj.optInt("minute", -1)
                val duration = obj.optInt("durationMinutes", 45)
                val title = obj.optString("title", "الورد اليومي")
                val type = obj.optString("type", "quran")

                if (hour in 0..23 && minute in 0..59) {
                    val startMinute = hour * 60 + minute
                    val endMinute = startMinute + duration

                    if (endMinute >= 1440) {
                        val wrapEnd = endMinute % 1440
                        if (nowMinuteOfDay >= (startMinute - 5) || nowMinuteOfDay <= wrapEnd) {
                            return Triple(true, title, type)
                        }
                    } else {
                        if (nowMinuteOfDay in (startMinute - 5)..endMinute) {
                            return Triple(true, title, type)
                        }
                    }
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return Triple(false, null, null)
    }
}
