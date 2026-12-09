package com.morningbrief.morning_brief

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Home screen widget showing the morning briefing.
 *
 * All values are written from Dart through `HomeWidget.saveWidgetData`, so this
 * provider only maps stored strings onto the layout.
 */
class MorningBriefWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.morning_brief_widget).apply {
                val pendingIntent =
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
                setOnClickPendingIntent(R.id.widget_container, pendingIntent)

                setTextViewText(
                    R.id.widget_title,
                    widgetData.getString("title", null) ?: "Morning Brief",
                )
                setTextViewText(
                    R.id.widget_temp,
                    widgetData.getString("temp", null) ?: "--",
                )
                setTextViewText(
                    R.id.widget_kind,
                    widgetData.getString("kind", null) ?: "",
                )
                setTextViewText(
                    R.id.widget_agenda,
                    widgetData.getString("agenda", null) ?: "",
                )
                setTextViewText(
                    R.id.widget_checklist,
                    widgetData.getString("checklist", null) ?: "",
                )
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
