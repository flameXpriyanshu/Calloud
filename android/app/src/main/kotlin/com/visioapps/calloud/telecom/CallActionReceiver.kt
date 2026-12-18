package com.visioapps.calloud.telecom

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.visioapps.calloud.whatsapp.WhatsAppCallManager

// Handles the Decline, Silence and Hang up buttons shown inside call notifications.
class CallActionReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_DECLINE -> CallManager.ringingCallId()?.let { CallManager.reject(it) }
            ACTION_SILENCE -> CallManager.silenceRinging(context)
            ACTION_HANGUP -> CallManager.hangupForeground()
            ACTION_WHATSAPP_DECLINE -> WhatsAppCallManager.decline(context)
        }
    }

    companion object {
        const val ACTION_DECLINE = "com.visioapps.calloud.DECLINE"
        const val ACTION_SILENCE = "com.visioapps.calloud.SILENCE"
        const val ACTION_HANGUP = "com.visioapps.calloud.HANGUP"
        const val ACTION_WHATSAPP_DECLINE = "com.visioapps.calloud.WHATSAPP_DECLINE"

        // Builds the tap action for a notification button.
        fun pendingIntent(ctx: Context, action: String, requestCode: Int): PendingIntent {
            val intent = Intent(ctx, CallActionReceiver::class.java).setAction(action)
            return PendingIntent.getBroadcast(
                ctx,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
    }
}
