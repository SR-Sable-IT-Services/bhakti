package com.sablesit.bhakti

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Shows today's tithi, forecast headline and the next festival. The app
 * stores one entry per date (JSON in the shared widget preferences); the
 * widget picks the entry for the current date, so it stays right without the
 * app running. A missing entry shows the "open Bhakti" hint.
 */
class BhaktiWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        var title = ""
        var subtitle = ""
        var footer = ""
        try {
            val days = JSONArray(widgetData.getString("days", "[]"))
            for (i in 0 until days.length()) {
                val d = days.getJSONObject(i)
                if (d.getString("date") == today) {
                    title = d.optString("title")
                    subtitle = d.optString("subtitle")
                    footer = d.optString("footer")
                    break
                }
            }
        } catch (_: Exception) {
            // Corrupt data: fall through to the hint below.
        }
        if (title.isEmpty()) {
            title = widgetData.getString("empty", "") ?: ""
            subtitle = ""
            footer = ""
        }

        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val tap = launch?.let {
            PendingIntent.getActivity(
                context, 0, it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.bhakti_widget).apply {
                setTextViewText(R.id.widget_title, title)
                setTextViewText(R.id.widget_subtitle, subtitle)
                setTextViewText(R.id.widget_footer, footer)
                // Empty lines are hidden so a short widget does not show gaps.
                setViewVisibility(
                    R.id.widget_subtitle,
                    if (subtitle.isEmpty()) View.GONE else View.VISIBLE,
                )
                setViewVisibility(
                    R.id.widget_footer,
                    if (footer.isEmpty()) View.GONE else View.VISIBLE,
                )
                // One sentence for TalkBack instead of three separate fragments.
                setContentDescription(
                    R.id.widget_root,
                    listOf(title, subtitle, footer).filter { it.isNotEmpty() }.joinToString(". "),
                )
                if (tap != null) setOnClickPendingIntent(R.id.widget_root, tap)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
