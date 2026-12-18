package com.visioapps.calloud.util

import android.app.ActivityOptions
import android.app.PendingIntent
import android.content.Context
import android.os.Build
import android.util.Log

// Presses another app's notification button (used for WhatsApp Answer/Decline).
object PendingIntentSender {

    // Returns true if the button press was delivered.
    fun send(ctx: Context, pendingIntent: PendingIntent): Boolean = try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            // Android 14+: let WhatsApp open its call screen as if the user tapped its notification.
            @Suppress("DEPRECATION")
            val options = ActivityOptions.makeBasic()
                .setPendingIntentBackgroundActivityStartMode(ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED)
                .toBundle()
            pendingIntent.send(ctx, 0, null, null, null, null, options)
        } else {
            pendingIntent.send()
        }
        true
    } catch (e: Exception) {
        Log.w("PendingIntentSender", "Could not press the notification button", e)
        false
    }
}
