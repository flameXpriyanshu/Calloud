package com.visioapps.calloud.whatsapp

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log

// Watches notifications (with the user's "Notification access" permission) to spot WhatsApp calls.
class WhatsAppListenerService : NotificationListenerService() {

    override fun onListenerConnected() {
        super.onListenerConnected()
        try {
            WhatsAppCallManager.onListenerConnected(this, activeNotifications ?: emptyArray())
        } catch (e: SecurityException) {
            Log.w("WhatsAppListener", "Could not read active notifications", e)
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        if (sbn.packageName !in WhatsAppCallManager.PACKAGES) return
        WhatsAppCallManager.onNotificationPosted(this, sbn)
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        if (sbn.packageName !in WhatsAppCallManager.PACKAGES) return
        WhatsAppCallManager.onNotificationRemoved(this, sbn)
    }
}
