package com.wird.app.wird_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.net.Uri
import android.util.Log
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import kotlin.math.cos
import kotlin.math.sin

class HijriQiblaWidgetProvider : HomeWidgetProvider() {

    companion object {
        private const val TAG = "HijriQiblaWidget"

        private val MOON_PHASE_DRAWABLES = intArrayOf(
            R.drawable.ic_moon_0_new,
            R.drawable.ic_moon_1_waxing_crescent,
            R.drawable.ic_moon_2_first_quarter,
            R.drawable.ic_moon_3_waxing_gibbous,
            R.drawable.ic_moon_4_full,
            R.drawable.ic_moon_5_waning_gibbous,
            R.drawable.ic_moon_6_last_quarter,
            R.drawable.ic_moon_7_waning_crescent
        )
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
            } catch (e: Exception) {
                Log.e(TAG, "Error updating Hijri widget #$widgetId", e)
            }
        }
    }

    private fun buildRemoteViews(context: Context, widgetData: SharedPreferences): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.hijri_qibla_widget_layout)

        val hijriDate = widgetData.getString("hijri_date", "14 جمادى الأولى 1448 هـ")
            ?: "14 جمادى الأولى 1448 هـ"
        val gregorianDate = widgetData.getString("gregorian_date", "27 نوفمبر 2026 م")
            ?: "27 نوفمبر 2026 م"
        val tahajjudTime = widgetData.getString("tahajjud_time", "الثلث الأخير: 02:15 ص")
            ?: "الثلث الأخير: 02:15 ص"
        val moonPhase = widgetData.getString("moon_phase", "بدر مكتمل")
            ?.replace("منزلة القمر: ", "")
            ?: "بدر مكتمل"
        val beedStatus = widgetData.getString("beed_status", "الأيام البيض")
            ?: "الأيام البيض"
        val qiblaHeading = widgetData.getString("qibla_heading", "136° جنوب شرق")
            ?.replace("اتجاه القبلة: ", "")
            ?: "136° جنوب شرق"
        val dailySunnah = widgetData.getString("daily_sunnah", "سنة اليوم: أذكار الصباح والمساء")
            ?: "سنة اليوم: أذكار الصباح والمساء"

        val moonPhaseIdx = getIntValue(widgetData, "moon_phase_index").coerceIn(0, MOON_PHASE_DRAWABLES.size - 1)
        val qiblaAngle = getDoubleValue(widgetData, "qibla_angle", 136.0)

        views.setTextViewText(R.id.hijri_date_title, hijriDate)
        views.setTextViewText(R.id.gregorian_date_subtitle, gregorianDate)
        views.setTextViewText(R.id.tahajjud_time_text, tahajjudTime.replace("الثلث الأخير من الليل يبدأ:", "الثلث الأخير:"))
        views.setTextViewText(R.id.moon_phase_title, moonPhase)
        views.setTextViewText(R.id.beed_status_text, beedStatus)
        views.setTextViewText(R.id.qibla_heading_text, qiblaHeading)
        views.setTextViewText(R.id.daily_sunnah_text, dailySunnah)

        views.setImageViewResource(R.id.moon_phase_icon, MOON_PHASE_DRAWABLES[moonPhaseIdx])
        views.setImageViewBitmap(R.id.qibla_compass_bitmap, renderQiblaCompassBitmap(qiblaAngle))

        val launchHijriIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("wird://open_hijri")
        )
        views.setOnClickPendingIntent(R.id.hijri_widget_root, launchHijriIntent)

        val launchQiblaIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("wird://open_qibla_compass")
        )
        views.setOnClickPendingIntent(R.id.qibla_card, launchQiblaIntent)

        return views
    }

    private fun renderQiblaCompassBitmap(angleDeg: Double): Bitmap {
        val size = 128
        val cx = size / 2f
        val cy = size / 2f
        val radius = size * 0.43f

        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val ringPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#083B29")
            style = Paint.Style.STROKE
            strokeWidth = 4f
        }
        val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#F4EFE4")
            style = Paint.Style.FILL
        }
        canvas.drawCircle(cx, cy, radius, bgPaint)
        canvas.drawCircle(cx, cy, radius, ringPaint)

        // North marker dot at top
        val northPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#D97706")
            style = Paint.Style.FILL
        }
        canvas.drawCircle(cx, cy - radius + 8f, 4.5f, northPaint)

        // Draw directional Qibla arrow rotated to angleDeg (0 = North, clockwise)
        val rad = Math.toRadians(angleDeg - 90.0)
        val tipX = (cx + cos(rad) * (radius * 0.72f)).toFloat()
        val tipY = (cy + sin(rad) * (radius * 0.72f)).toFloat()
        val tailX = (cx - cos(rad) * (radius * 0.42f)).toFloat()
        val tailY = (cy - sin(rad) * (radius * 0.42f)).toFloat()

        val perpRad = rad + Math.PI / 2.0
        val wingX1 = (cx + cos(perpRad) * 9f).toFloat()
        val wingY1 = (cy + sin(perpRad) * 9f).toFloat()
        val wingX2 = (cx - cos(perpRad) * 9f).toFloat()
        val wingY2 = (cy - sin(perpRad) * 9f).toFloat()

        val arrowPath = Path().apply {
            moveTo(tipX, tipY)
            lineTo(wingX1, wingY1)
            lineTo(tailX, tailY)
            lineTo(wingX2, wingY2)
            close()
        }
        val arrowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#0E6B4B")
            style = Paint.Style.FILL
        }
        canvas.drawPath(arrowPath, arrowPaint)

        // Gold center pivot
        val pivotPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#E5A93C")
            style = Paint.Style.FILL
        }
        canvas.drawCircle(cx, cy, 5f, pivotPaint)

        return bitmap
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

    private fun getDoubleValue(prefs: SharedPreferences, key: String, fallback: Double): Double {
        return when (val v = prefs.all[key]) {
            is Double -> v
            is Float -> v.toDouble()
            is Int -> v.toDouble()
            is Long -> v.toDouble()
            is Number -> v.toDouble()
            is String -> v.toDoubleOrNull() ?: fallback
            else -> fallback
        }
    }
}
