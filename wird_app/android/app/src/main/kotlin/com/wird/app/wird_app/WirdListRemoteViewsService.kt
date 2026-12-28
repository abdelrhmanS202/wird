package com.wird.app.wird_app

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.text.SpannableString
import android.text.Spanned
import android.text.style.StrikethroughSpan
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONArray
import java.util.Calendar

class WirdListRemoteViewsService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return WirdListRemoteViewsFactory(this.applicationContext, intent)
    }
}

class WirdListRemoteViewsFactory(
    private val context: Context,
    private val intent: Intent
) : RemoteViewsService.RemoteViewsFactory {

    data class WirdItem(
        val id: Int,
        val title: String,
        val isCompletedToday: Boolean,
        val targetUnits: Int,
        val type: String,
        val scheduledTimeMinutes: Int, // 0..1439 minutes from midnight
        val formattedTime: String
    )

    private val items = ArrayList<WirdItem>()

    override fun onCreate() {
        loadData()
    }

    override fun onDataSetChanged() {
        loadData()
    }

    private fun loadData() {
        items.clear()
        try {
            val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            var rawJson = flutterPrefs.getString("flutter.CACHED_USER_WIRDS", null)

            if (rawJson == null) {
                val widgetPrefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
                rawJson = widgetPrefs.getString("wirds_json", null)
            }

            if (rawJson != null) {
                val array = JSONArray(rawJson)
                val todayStr = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
                val rawList = ArrayList<WirdItem>()

                for (i in 0 until array.length()) {
                    val obj = array.getJSONObject(i)
                    val id = obj.optInt("id", i + 1)
                    val title = obj.optString("title", "ورد")
                    val lastDate = obj.optString("last_completed_date", "")
                    val isDoneExplicit = obj.optBoolean("is_completed_today", false)
                    val isDone = isDoneExplicit || (lastDate == todayStr)
                    val targetUnits = obj.optInt("target_units", 1)
                    val type = obj.optString("type", "general")

                    // Extract scheduled time (fixed_time or prayer_time)
                    val fixedTime = obj.optString("fixed_time", "")
                    var minutes = 12 * 60 // Default 12:00 PM
                    var formattedTime = "طوال اليوم"

                    if (fixedTime.isNotEmpty() && fixedTime.contains(":")) {
                        try {
                            val parts = fixedTime.split(":")
                            val h = parts[0].trim().toInt()
                            val m = parts[1].trim().toInt()
                            minutes = h * 60 + m

                            val amPm = if (h < 12) "ص" else "م"
                            val displayH = when {
                                h == 0 -> 12
                                h > 12 -> h - 12
                                else -> h
                            }
                            formattedTime = String.format("%02d:%02d %s", displayH, m, amPm)
                        } catch (_: Exception) {}
                    } else {
                        val prayer = obj.optString("prayer_name", "")
                        if (prayer.isNotEmpty()) {
                            formattedTime = when (prayer.lowercase()) {
                                "fajr" -> "مع الفجر"
                                "dhuhr" -> "مع الظهر"
                                "asr" -> "مع العصر"
                                "maghrib" -> "مع المغرب"
                                "isha" -> "مع العشاء"
                                else -> prayer
                            }
                            minutes = when (prayer.lowercase()) {
                                "fajr" -> 5 * 60
                                "dhuhr" -> 12 * 60 + 15
                                "asr" -> 15 * 60 + 30
                                "maghrib" -> 18 * 60
                                "isha" -> 19 * 60 + 30
                                else -> 12 * 60
                            }
                        }
                    }

                    rawList.add(WirdItem(id, title, isDone, targetUnits, type, minutes, formattedTime))
                }

                // Sort chronologically by scheduled time of day (Earliest hours first!)
                rawList.sortBy { it.scheduledTimeMinutes }
                items.addAll(rawList)
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    override fun onDestroy() {
        items.clear()
    }

    override fun getCount(): Int = items.size

    override fun getViewAt(position: Int): RemoteViews {
        if (position !in items.indices) {
            return RemoteViews(context.packageName, R.layout.wird_item_card)
        }

        val item = items[position]
        val views = RemoteViews(context.packageName, R.layout.wird_item_card)

        // Calculate if this wird is approaching (within 30 minutes from now or current hour)
        val cal = Calendar.getInstance()
        val nowMinutes = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)
        val diff = item.scheduledTimeMinutes - nowMinutes
        val isApproaching = !item.isCompletedToday && (diff in -15..30)

        // 1. Background tint and urgent alert
        if (isApproaching) {
            views.setInt(R.id.wird_item_card, "setBackgroundResource", R.drawable.widget_card_urgent_bg)
            views.setViewVisibility(R.id.wird_item_urgent_container, View.VISIBLE)
            val diffStr = if (diff > 0) "متبقي $diff د" else "حان موعده الآن"
            views.setTextViewText(R.id.wird_item_urgent_text, diffStr)
        } else {
            views.setInt(R.id.wird_item_card, "setBackgroundResource", R.drawable.widget_card_bg)
            views.setViewVisibility(R.id.wird_item_urgent_container, View.GONE)
        }

        // 2. Title and Strikethrough
        if (item.isCompletedToday) {
            val span = SpannableString(item.title)
            span.setSpan(StrikethroughSpan(), 0, item.title.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            views.setTextViewText(R.id.wird_item_title, span)
            views.setTextColor(R.id.wird_item_title, Color.parseColor("#7A8B84"))
            views.setImageViewResource(R.id.wird_item_checkbox, R.drawable.ic_check_circle)
            views.setTextViewText(R.id.wird_item_subtitle, "تم الإنجاز اليوم — تقبّل الله")
            views.setTextColor(R.id.wird_item_subtitle, Color.parseColor("#4C8A60"))
        } else {
            views.setTextViewText(R.id.wird_item_title, item.title)
            views.setTextColor(R.id.wird_item_title, if (isApproaching) Color.parseColor("#C0392B") else Color.parseColor("#083B29"))
            views.setImageViewResource(R.id.wird_item_checkbox, R.drawable.ic_circle_outline)

            val unitDesc = when (item.type) {
                "quran" -> "المطلوب: ${item.targetUnits} صفحة"
                "adhkar" -> "الأذكار المقررة"
                "hadith" -> "المطلوب: ${item.targetUnits} أحاديث"
                else -> "المطلوب: ${item.targetUnits}"
            }
            views.setTextViewText(R.id.wird_item_subtitle, unitDesc)
            views.setTextColor(R.id.wird_item_subtitle, Color.parseColor("#667770"))
        }

        // 3. Time label
        views.setTextViewText(R.id.wird_item_time, item.formattedTime)
        views.setTextColor(R.id.wird_item_time, if (isApproaching) Color.parseColor("#C0392B") else Color.parseColor("#0E4A35"))

        // 4. Fill-in intent for instant toggle
        val fillInIntent = Intent().apply {
            data = Uri.parse("wird://toggle?id=${item.id}")
        }
        views.setOnClickFillInIntent(R.id.wird_item_card, fillInIntent)

        return views
    }

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount(): Int = 1

    override fun getItemId(position: Int): Long = items.getOrNull(position)?.id?.toLong() ?: position.toLong()

    override fun hasStableIds(): Boolean = true
}
