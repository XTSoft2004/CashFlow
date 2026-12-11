package com.xuantruong.cash_flow

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.util.concurrent.ConcurrentLinkedQueue

class BankNotificationListenerService : NotificationListenerService() {
    companion object {
        @Volatile
        var onNotificationReceived: ((Map<String, String>) -> Unit)? = null

        private val pendingQueue = ConcurrentLinkedQueue<Map<String, String>>()

        fun drainPending(): List<Map<String, String>> {
            val items = mutableListOf<Map<String, String>>()
            while (true) {
                val item = pendingQueue.poll() ?: break
                items.add(item)
            }
            return items
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val pkg = sbn.packageName ?: return
        if (pkg == applicationContext.packageName) return
        val notification = sbn.notification ?: return
        if ((notification.flags and Notification.FLAG_GROUP_SUMMARY) != 0) return

        val extras = notification.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim()
        val body = (bigText?.takeIf { it.isNotEmpty() } ?: text).orEmpty()
        if (title.isEmpty() && body.isEmpty()) return

        val payload = mapOf(
            "packageName" to pkg,
            "title" to title,
            "body" to body,
        )

        val listener = onNotificationReceived
        if (listener != null) {
            listener(payload)
        } else {
            if (pendingQueue.size >= 50) {
                pendingQueue.poll()
            }
            pendingQueue.add(payload)
        }
    }
}
