package com.wird.app.wird_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Non-exported internal BroadcastReceiver handling home screen widget clicks
 * so external third-party apps cannot forge Wird toggles or Sebha taps.
 */
class InternalWidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            WirdWidgetProvider.ACTION_TOGGLE_WIRD -> {
                val wirdId = intent.data?.getQueryParameter("id")?.toIntOrNull()
                if (wirdId != null) {
                    WirdWidgetProvider.handleInstantWirdToggle(context, wirdId)
                }
            }
            SebhaWidgetProvider.ACTION_TAP_SEBHA -> {
                SebhaWidgetProvider.handleInstantSebhaTap(context)
            }
        }
    }
}
