package com.silah.rakat_counter

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class PrayerWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val now = System.currentTimeMillis()
        var nextName = "-"
        var nextTime = ""
        for (i in 0 until 10) {
            val t = widgetData.getString("t$i", null)?.toLongOrNull() ?: continue
            if (t > now) {
                nextName = widgetData.getString("n$i", "-") ?: "-"
                nextTime = SimpleDateFormat("hh:mm a", Locale.getDefault()).format(Date(t))
                break
            }
        }
        val title = widgetData.getString("title", "") ?: ""
        val list = widgetData.getString("list", "") ?: ""

        appWidgetIds.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.prayer_widget)
            views.setTextViewText(R.id.w_title, title)
            views.setTextViewText(R.id.w_next, "$nextName  $nextTime")
            views.setTextViewText(R.id.w_list, list)
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
