package com.lovely.lovely_app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import com.google.firebase.FirebaseApp
import com.google.firebase.messaging.FirebaseMessaging
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar

object PushNotifications {
    const val CHANNEL = "com.lovely.lovely_app/push"
    private const val ENABLE_METHOD = "enable"
    private const val DISABLE_METHOD = "disable"
    private const val PREFERENCES = "push_notifications"
    private const val TOKEN = "token"
    private const val ENABLED = "enabled"
    private const val TITLE = "title"
    private const val BODY = "body"
    private const val CHANNEL_ID = "channelId"
    private const val CHANNEL_NAME = "channelName"
    private const val CHANNEL_DESCRIPTION = "channelDescription"
    private const val NOTIFICATION_ID = "id"
    private const val QUIET_START = "quietStart"
    private const val QUIET_END = "quietEnd"
    private const val HIDDEN = "hidden"
    private const val DEFERRED = "deferred"
    private const val MESSAGE_TYPE = "type"
    private const val PERSPECTIVE_TYPE = "perspective"
    private const val MINUTES_PER_DAY = 24 * 60

    fun handle(context: Context, call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            ENABLE_METHOD -> enable(context, call, result)
            DISABLE_METHOD -> result.success(disable(context))
            else -> result.notImplemented()
        }
    }

    private fun preferences(context: Context) =
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)

    private fun configured(context: Context) = FirebaseApp.getApps(context).isNotEmpty()

    private fun enable(context: Context, call: MethodCall, result: MethodChannel.Result) {
        if (!configured(context)) {
            result.success(null)
            return
        }
        val editor = preferences(context).edit().putBoolean(ENABLED, true)
        listOf(TITLE, BODY, CHANNEL_ID, CHANNEL_NAME, CHANNEL_DESCRIPTION)
            .forEach { editor.putString(it, call.argument<String>(it)) }
        listOf(NOTIFICATION_ID, QUIET_START, QUIET_END)
            .forEach { editor.putInt(it, call.argument<Number>(it)?.toInt() ?: 0) }
        editor.putBoolean(HIDDEN, call.argument<Boolean>(HIDDEN) ?: true).apply()
        FirebaseMessaging.getInstance().token.addOnCompleteListener { task ->
            val token = if (task.isSuccessful) task.result else null
            if (token != null && preferences(context).getBoolean(ENABLED, false)) {
                preferences(context).edit().putString(TOKEN, token).apply()
            }
            result.success(token)
        }
    }

    private fun disable(context: Context): String? {
        val token = preferences(context).getString(TOKEN, null)
        preferences(context).edit().clear().apply()
        cancelDeferred(context)
        if (token != null && configured(context)) FirebaseMessaging.getInstance().deleteToken()
        return token
    }

    fun receive(context: Context, data: Map<String, String>) {
        if (data[MESSAGE_TYPE] == PERSPECTIVE_TYPE) deliver(context)
    }

    fun rearm(context: Context) {
        if (preferences(context).getBoolean(DEFERRED, false)) deliver(context)
    }

    fun cancelDeferred(context: Context) {
        preferences(context).edit().remove(DEFERRED).apply()
        context.getSystemService(AlarmManager::class.java).cancel(deferred(context))
    }

    private fun deliver(context: Context) {
        val preferences = preferences(context)
        if (!preferences.getBoolean(ENABLED, false)) return
        val quietFor = minutesUntilQuietEnds(
            preferences.getInt(QUIET_START, 0),
            preferences.getInt(QUIET_END, 0),
        )
        if (quietFor == 0) {
            show(context)
            return
        }
        preferences.edit().putBoolean(DEFERRED, true).apply()
        context.getSystemService(AlarmManager::class.java).setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            System.currentTimeMillis() + quietFor * 60_000L,
            deferred(context),
        )
    }

    private fun minutesUntilQuietEnds(start: Int, end: Int): Int {
        val now = Calendar.getInstance()
        val minute = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)
        val quiet = when {
            start == end -> false
            start < end -> minute in start until end
            else -> minute >= start || minute < end
        }
        return if (quiet) (end - minute + MINUTES_PER_DAY) % MINUTES_PER_DAY else 0
    }

    private fun deferred(context: Context) = PendingIntent.getBroadcast(
        context,
        0,
        Intent(context, DeferredPushReceiver::class.java),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    fun show(context: Context) {
        val preferences = preferences(context)
        if (!preferences.getBoolean(ENABLED, false)) return
        preferences.edit().remove(DEFERRED).apply()
        val channelId = preferences.getString(CHANNEL_ID, null) ?: return
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                preferences.getString(CHANNEL_NAME, null),
                NotificationManager.IMPORTANCE_DEFAULT,
            )
            channel.description = preferences.getString(CHANNEL_DESCRIPTION, null)
            manager.createNotificationChannel(channel)
        }
        val open = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val visibility = if (preferences.getBoolean(HIDDEN, true)) {
            NotificationCompat.VISIBILITY_SECRET
        } else {
            NotificationCompat.VISIBILITY_PRIVATE
        }
        manager.notify(
            preferences.getInt(NOTIFICATION_ID, 0),
            NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(preferences.getString(TITLE, null))
                .setContentText(preferences.getString(BODY, null))
                .setVisibility(visibility)
                .setOnlyAlertOnce(true)
                .setAutoCancel(true)
                .setContentIntent(
                    PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_IMMUTABLE),
                )
                .build(),
        )
    }
}

class PushMessagingService : FirebaseMessagingService() {
    override fun onMessageReceived(message: RemoteMessage) {
        PushNotifications.receive(this, message.data)
    }
}

class DeferredPushReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED ->
                PushNotifications.rearm(context)
            else -> PushNotifications.show(context)
        }
    }
}
