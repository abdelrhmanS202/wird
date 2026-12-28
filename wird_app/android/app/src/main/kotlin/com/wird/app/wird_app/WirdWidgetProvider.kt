package com.wird.app.wird_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.util.Log
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject

class WirdWidgetProvider : HomeWidgetProvider() {

    companion object {
        private const val TAG = "WirdWidgetProvider"
        const val ACTION_TOGGLE_WIRD = "com.wird.app.ACTION_TOGGLE_WIRD"

        fun handleInstantWirdToggle(context: Context, wirdId: Int) {
            try {
                var toggledDone = false
                var completedCount = 0
                var totalCount = 0

                val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                val rawWirds = flutterPrefs.getString("flutter.CACHED_USER_WIRDS", null)
                val todayStr = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())

                if (rawWirds != null) {
                    val array = JSONArray(rawWirds)
                    totalCount = array.length()

                    for (idx in 0 until array.length()) {
                        val item = array.getJSONObject(idx)
                        val id = item.optInt("id")
                        var isDone = item.optBoolean("is_completed_today", false) || (item.optString("last_completed_date") == todayStr)

                        if (id == wirdId) {
                            if (!isDone) {
                                // Require Voice Oath inside the app before marking wird completed!
                                val oathIntent = Intent(context, MainActivity::class.java).apply {
                                    action = Intent.ACTION_VIEW
                                    data = Uri.parse("wird://verify_oath?id=$wirdId")
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                                }
                                context.startActivity(oathIntent)
                                return
                            }
                            isDone = false
                            toggledDone = false
                            item.put("last_completed_date", JSONObject.NULL)
                            item.put("is_completed_today", false)
                        }

                        if (isDone) completedCount++
                    }

                    // Atomically update cached wirds + sync queue in one editor commit (no concurrent HomeWidgetBackgroundReceiver race)
                    val queueRaw = flutterPrefs.getString("flutter.SYNC_QUEUE_WIRD_TOGGLES", "[]") ?: "[]"
                    val queueArr = try { JSONArray(queueRaw) } catch (_: Exception) { JSONArray() }
                    val filtered = JSONArray()
                    for (qIdx in 0 until queueArr.length()) {
                        val qObj = queueArr.optJSONObject(qIdx) ?: continue
                        if (!(qObj.optInt("wird_id") == wirdId && qObj.optString("log_date") == todayStr)) {
                            filtered.put(qObj)
                        }
                    }
                    filtered.put(JSONObject().apply {
                        put("wird_id", wirdId)
                        put("completed", toggledDone)
                        put("log_date", todayStr)
                    })

                    flutterPrefs.edit()
                        .putString("flutter.CACHED_USER_WIRDS", array.toString())
                        .putString("flutter.SYNC_QUEUE_WIRD_TOGGLES", filtered.toString())
                        .apply()
                }

                val widgetPrefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
                val percent = if (totalCount > 0) (completedCount * 100 / totalCount) else 0
                widgetPrefs.edit()
                    .putString("wird_summary", "$completedCount من $totalCount ($percent%)")
                    .putInt("wird_progress_percent", percent)
                    .apply()

                val appWidgetManager = AppWidgetManager.getInstance(context)
                val thisWidget = ComponentName(context, WirdWidgetProvider::class.java)
                val allWidgetIds = appWidgetManager.getAppWidgetIds(thisWidget)

                val updatedViews = buildRemoteViews(context, widgetPrefs)
                allWidgetIds.forEach { id ->
                    appWidgetManager.updateAppWidget(id, updatedViews)
                    appWidgetManager.notifyAppWidgetViewDataChanged(id, R.id.wirds_list_view)
                }
            } catch (e: Exception) {
                Log.e(TAG, "Error in handleInstantWirdToggle", e)
            }
        }

        internal fun buildRemoteViews(context: Context, widgetData: SharedPreferences): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.wird_widget_layout)

            // 1. Prayer Times Banner with Chronometer (Live countdown / countup)
            val prayerTitle = widgetData.getString("prayer_title", "مواقيت الصلاة") ?: "مواقيت الصلاة"
            val prayerSubtext = widgetData.getString("prayer_subtext", "• الأذان --:--") ?: "• الأذان --:--"
            val isPrayerActive = widgetData.getBoolean("prayer_is_active", false)

            val targetMillis = getLongValue(widgetData, "prayer_target_timestamp")
            val azanMillis = getLongValue(widgetData, "prayer_azan_timestamp")
            val nowWall = System.currentTimeMillis()

            views.setTextViewText(R.id.prayer_title, prayerTitle)
            views.setTextViewText(R.id.prayer_subtext, prayerSubtext)

            if (isPrayerActive && azanMillis > 0L) {
                val elapsed = (nowWall - azanMillis).coerceAtLeast(0L)
                val base = SystemClock.elapsedRealtime() - elapsed
                views.setChronometer(R.id.prayer_chronometer, base, "%s", true)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    views.setChronometerCountDown(R.id.prayer_chronometer, false)
                }
            } else if (targetMillis > nowWall) {
                val remaining = targetMillis - nowWall
                val base = SystemClock.elapsedRealtime() + remaining
                views.setChronometer(R.id.prayer_chronometer, base, "%s", true)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    views.setChronometerCountDown(R.id.prayer_chronometer, true)
                }
            } else {
                views.setChronometer(R.id.prayer_chronometer, SystemClock.elapsedRealtime(), "%s", false)
            }

            // 2. Daily 5 Prayers Tracker Dots & Connected Timeline Progress Line
            val fajrTs = getLongValue(widgetData, "prayer_fajr_ts")
            val dhuhrTs = getLongValue(widgetData, "prayer_dhuhr_ts")
            val asrTs = getLongValue(widgetData, "prayer_asr_ts")
            val maghribTs = getLongValue(widgetData, "prayer_maghrib_ts")
            val ishaTs = getLongValue(widgetData, "prayer_isha_ts")

            views.setImageViewResource(R.id.dot_fajr, if (fajrTs > 0L && nowWall >= fajrTs) R.drawable.ic_prayer_dot_active else R.drawable.ic_prayer_dot_inactive)
            views.setImageViewResource(R.id.dot_dhuhr, if (dhuhrTs > 0L && nowWall >= dhuhrTs) R.drawable.ic_prayer_dot_active else R.drawable.ic_prayer_dot_inactive)
            views.setImageViewResource(R.id.dot_asr, if (asrTs > 0L && nowWall >= asrTs) R.drawable.ic_prayer_dot_active else R.drawable.ic_prayer_dot_inactive)
            views.setImageViewResource(R.id.dot_maghrib, if (maghribTs > 0L && nowWall >= maghribTs) R.drawable.ic_prayer_dot_active else R.drawable.ic_prayer_dot_inactive)
            views.setImageViewResource(R.id.dot_isha, if (ishaTs > 0L && nowWall >= ishaTs) R.drawable.ic_prayer_dot_active else R.drawable.ic_prayer_dot_inactive)

            // Guard all 5 timeline timestamps > 0 and strictly ordered before computing timeline progress
            var timelineProgress = 0
            if (fajrTs > 0L && dhuhrTs > fajrTs && asrTs > dhuhrTs && maghribTs > asrTs && ishaTs > maghribTs) {
                timelineProgress = when {
                    nowWall < fajrTs -> 5
                    nowWall in fajrTs until dhuhrTs -> {
                        val span = (dhuhrTs - fajrTs).coerceAtLeast(1L)
                        val frac = (nowWall - fajrTs).toDouble() / span
                        (10 + frac * 20).toInt()
                    }
                    nowWall in dhuhrTs until asrTs -> {
                        val span = (asrTs - dhuhrTs).coerceAtLeast(1L)
                        val frac = (nowWall - dhuhrTs).toDouble() / span
                        (30 + frac * 25).toInt()
                    }
                    nowWall in asrTs until maghribTs -> {
                        val span = (maghribTs - asrTs).coerceAtLeast(1L)
                        val frac = (nowWall - asrTs).toDouble() / span
                        (55 + frac * 25).toInt()
                    }
                    nowWall in maghribTs until ishaTs -> {
                        val span = (ishaTs - maghribTs).coerceAtLeast(1L)
                        val frac = (nowWall - maghribTs).toDouble() / span
                        (80 + frac * 20).toInt()
                    }
                    else -> 100
                }.coerceIn(0, 100)
            }
            views.setProgressBar(R.id.prayer_timeline_progress, 100, timelineProgress, false)

            // 3. Wirds Progress Summary & Horizontal Progress Bar
            val summary = widgetData.getString("wird_summary", "أوراد اليوم") ?: "أوراد اليوم"
            val progressPercent = getIntValue(widgetData, "wird_progress_percent")
            views.setTextViewText(R.id.wird_summary, summary)
            views.setProgressBar(R.id.wirds_progress_bar, 100, progressPercent, false)

            // 4. Scrollable ListView of All Wirds (with RemoteViewsService)
            val listServiceIntent = Intent(context, WirdListRemoteViewsService::class.java).apply {
                data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
            }
            views.setRemoteAdapter(R.id.wirds_list_view, listServiceIntent)
            views.setEmptyView(R.id.wirds_list_view, R.id.wirds_empty_view)

            // Route list item fill-in intents through non-exported InternalWidgetActionReceiver
            val mutableFlags = if (Build.VERSION.SDK_INT >= 31) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val toggleTemplate = Intent(context, InternalWidgetActionReceiver::class.java).apply {
                action = ACTION_TOGGLE_WIRD
            }
            val pendingTemplate = PendingIntent.getBroadcast(context, 7777, toggleTemplate, mutableFlags)
            views.setPendingIntentTemplate(R.id.wirds_list_view, pendingTemplate)

            // 5. Real Wird / Mushaf Bookmark Button
            val bookmarkText = widgetData.getString("quran_bookmark", "افتح المصحف: سورة الفاتحة — ص 1")
                ?: "افتح المصحف"
            val page = getIntValue(widgetData, "quran_page").coerceAtLeast(1)
            views.setTextViewText(R.id.bookmark_text, bookmarkText)

            val quranLaunchUri = Uri.parse("wird://open_quran?page=$page")
            val quranLaunchIntent = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                quranLaunchUri
            )
            views.setOnClickPendingIntent(R.id.bookmark_container, quranLaunchIntent)

            val prayerLaunchUri = Uri.parse("wird://open_prayer")
            val prayerLaunchIntent = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                prayerLaunchUri
            )
            views.setOnClickPendingIntent(R.id.prayer_container, prayerLaunchIntent)

            return views
        }

        private fun getLongValue(prefs: SharedPreferences, key: String): Long {
            return when (val v = prefs.all[key]) {
                is Long -> v
                is Int -> v.toLong()
                is Number -> v.toLong()
                is String -> v.toLongOrNull() ?: 0L
                else -> 0L
            }
        }

        private fun getIntValue(prefs: SharedPreferences, key: String): Int {
            return when (val v = prefs.all[key]) {
                is Int -> v
                is Long -> v.toInt()
                is Number -> v.toInt()
                is String -> v.toIntOrNull() ?: 0
                else -> 0
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            try {
                val views = buildRemoteViews(context, widgetData)
                appWidgetManager.updateAppWidget(widgetId, views)
                appWidgetManager.notifyAppWidgetViewDataChanged(widgetId, R.id.wirds_list_view)
            } catch (e: Exception) {
                Log.e(TAG, "Error updating widget #$widgetId", e)
            }
        }
    }
}
