package com.lovely.lovely_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import java.io.File
import java.text.DateFormat
import java.text.SimpleDateFormat
import java.util.Locale

class PhotoWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        if (ids.isEmpty()) return
        val views = render(context)
        ids.forEach { manager.updateAppWidget(it, views) }
    }

    companion object {
        private const val PREFERENCES = "photo_widget"
        private const val DIRECTORY = "photo_widget"
        private const val LOCALE = "locale"
        private const val PLACEHOLDER = "placeholder"
        private const val SHOWN = "shown"
        private const val SAMPLE_SIZE = 2
        private const val DAY_LINK = "com.lovely.lovelyapp://day/"

        fun publish(context: Context, locale: String, placeholder: String, photos: List<Map<String, Any>>) {
            val directory = directory(context)
            directory.deleteRecursively()
            directory.mkdirs()
            photos.forEach { File(directory, it["day"] as String).writeBytes(it["bytes"] as ByteArray) }
            preferences(context).edit()
                .putString(LOCALE, locale)
                .putString(PLACEHOLDER, placeholder)
                .apply()
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, PhotoWidget::class.java))
            PhotoWidget().onUpdate(context, manager, ids)
        }

        private fun directory(context: Context) = File(context.noBackupFilesDir, DIRECTORY)

        private fun preferences(context: Context) =
            context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)

        private fun render(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.photo_widget)
            val preferences = preferences(context)
            preferences.getString(PLACEHOLDER, null)
                ?.let { views.setTextViewText(R.id.photo_widget_placeholder, it) }
            views.setImageViewResource(R.id.photo_widget_image, 0)
            views.setViewVisibility(R.id.photo_widget_date, View.GONE)
            views.setViewVisibility(R.id.photo_widget_placeholder, View.VISIBLE)
            var open = Intent(context, MainActivity::class.java)
            val photos = directory(context).listFiles().orEmpty().toList()
            val shown = preferences.getString(SHOWN, null)
            val photo = photos.filter { it.name != shown }.ifEmpty { photos }.randomOrNull()
            val bitmap = photo?.let {
                BitmapFactory.decodeFile(it.path, BitmapFactory.Options().apply { inSampleSize = SAMPLE_SIZE })
            }
            if (photo != null && bitmap != null) {
                preferences.edit().putString(SHOWN, photo.name).apply()
                views.setImageViewBitmap(R.id.photo_widget_image, bitmap)
                views.setTextViewText(R.id.photo_widget_date, date(photo.name, preferences.getString(LOCALE, null)))
                views.setViewVisibility(R.id.photo_widget_date, View.VISIBLE)
                views.setViewVisibility(R.id.photo_widget_placeholder, View.GONE)
                open = open.setAction(Intent.ACTION_VIEW).setData(Uri.parse(DAY_LINK + photo.name))
            }
            views.setOnClickPendingIntent(
                R.id.photo_widget,
                PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_IMMUTABLE),
            )
            return views
        }

        private fun date(day: String, language: String?): String {
            val locale = language?.let { Locale(it) } ?: Locale.getDefault()
            val parsed = runCatching { SimpleDateFormat("yyyy-MM-dd", Locale.US).parse(day) }.getOrNull()
            return parsed?.let { DateFormat.getDateInstance(DateFormat.MEDIUM, locale).format(it) } ?: day
        }
    }
}
