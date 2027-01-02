package com.xtsoft.cashflow

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject

/**
 * Due-date reminders for loans. The list is kept in preferences so alarms can be
 * set again after a restart, when Android has dropped them.
 */
object DebtReminders {
    private const val PREFS = "debt_reminders"
    private const val KEY_ITEMS = "items"
    private const val CHANNEL_ID = "cashflow_debts"
    const val EXTRA_ID = "reminderId"

    fun replaceAll(context: Context, reminders: List<Map<String, Any?>>) {
        load(context).forEach { cancel(context, it.getString("id")) }
        val items = reminders.map { JSONObject(it) }
        save(context, items)
        items.forEach { schedule(context, it) }
    }

    fun restore(context: Context) = load(context).forEach { schedule(context, it) }

    fun fire(context: Context, id: String) {
        val items = load(context)
        val item = items.firstOrNull { it.getString("id") == id } ?: return
        save(context, items.filter { it !== item })
        notify(context, item)
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun load(context: Context): List<JSONObject> {
        val array = JSONArray(prefs(context).getString(KEY_ITEMS, "[]"))
        return (0 until array.length()).map { array.getJSONObject(it) }
    }

    private fun save(context: Context, items: List<JSONObject>) {
        prefs(context).edit().putString(KEY_ITEMS, JSONArray(items).toString()).apply()
    }

    private fun alarmIntent(context: Context, id: String): PendingIntent {
        val intent = Intent(context, DebtReminderReceiver::class.java).putExtra(EXTRA_ID, id)
        return PendingIntent.getBroadcast(
            context,
            id.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun alarms(context: Context) =
        context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    private fun cancel(context: Context, id: String) = alarms(context).cancel(alarmIntent(context, id))

    /** Inexact on purpose: no exact-alarm permission, and minutes do not matter here. */
    private fun schedule(context: Context, item: JSONObject) {
        alarms(context).setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            item.getLong("atMs"),
            alarmIntent(context, item.getString("id")),
        )
    }

    private fun notify(context: Context, item: JSONObject) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "Nhắc hạn vay nợ",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply { description = "Nhắc trước một ngày và đúng ngày tới hạn" },
            )
        }
        val id = item.getString("id").hashCode()
        val open = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("widgetAction", "open_debts")
        }
        val body = item.getString("body")
        manager.notify(
            id,
            NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_notification)
                .setColor(0xFF1E2357.toInt())
                .setContentTitle(item.getString("title"))
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setAutoCancel(true)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setContentIntent(
                    PendingIntent.getActivity(
                        context,
                        id,
                        open,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                    ),
                )
                .build(),
        )
    }
}

class DebtReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        DebtReminders.fire(context, intent?.getStringExtra(DebtReminders.EXTRA_ID) ?: return)
    }
}
