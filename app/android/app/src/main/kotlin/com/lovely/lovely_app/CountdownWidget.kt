package com.lovely.lovely_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

class CountdownWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val views = render(context)
        ids.forEach { manager.updateAppWidget(it, views) }
    }

    companion object {
        private const val PREFERENCES = "home_widget"
        private const val SNAPSHOT = "snapshot"

        fun publish(context: Context, snapshot: String) {
            context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .edit()
                .putString(SNAPSHOT, snapshot)
                .apply()
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, CountdownWidget::class.java))
            CountdownWidget().onUpdate(context, manager, ids)
        }

        private fun render(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.countdown_widget)
            val open = PendingIntent.getActivity(
                context,
                0,
                Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.countdown_widget, open)
            val stored = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
                .getString(SNAPSHOT, null) ?: return views
            val lines = runCatching { linesForToday(JSONObject(stored)) }.getOrNull() ?: return views
            views.setTextViewText(R.id.countdown_widget_headline, lines.getString(0))
            views.setTextViewText(R.id.countdown_widget_caption, lines.getString(1))
            return views
        }

        private fun linesForToday(snapshot: JSONObject) = SimpleDateFormat("yyyy-MM-dd", Locale.US)
            .apply {
                if (!snapshot.isNull("timezone")) {
                    timeZone = TimeZone.getTimeZone(snapshot.getString("timezone"))
                }
            }
            .format(Date())
            .let { today ->
                snapshot.getJSONObject("days").optJSONArray(today)
                    ?: snapshot.getJSONArray("fallback")
            }
    }
}
