package com.xtsoft.cashflow

import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.service.notification.NotificationListenerService
import android.util.Log

class BootCompletedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_LOCKED_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            Log.d("CashFlowNoti", "Boot/update receiver triggered: $action")
            // Before the first unlock the saved reminders cannot be read yet.
            if (action != Intent.ACTION_LOCKED_BOOT_COMPLETED) DebtReminders.restore(context)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                try {
                    NotificationListenerService.requestRebind(
                        ComponentName(context, BankNotificationListenerService::class.java),
                    )
                } catch (e: Exception) {
                    Log.w("CashFlowNoti", "requestRebind failed: ${e.message}")
                }
            }
        }
    }
}
