package com.visioapps.calloud.util

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.provider.Settings
import android.util.Log
import com.visioapps.calloud.MainActivity
import com.visioapps.calloud.bridge.LaunchRoutes
import com.visioapps.calloud.bridge.NavigationHub

// Opens the app's screen from background services (calls, WhatsApp, missed-call summary).
object Launcher {

    private const val TAG = "Launcher"

    // An intent that opens the app, optionally on a specific screen.
    fun mainIntent(ctx: Context, route: String? = null, action: String? = null, fromBackground: Boolean = false): Intent =
        Intent(ctx, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            route?.let { putExtra(LaunchRoutes.EXTRA_ROUTE, it) }
            action?.let { putExtra(LaunchRoutes.EXTRA_ACTION, it) }
            putExtra(LaunchRoutes.EXTRA_FROM_BACKGROUND, fromBackground)
        }

    // The same intent wrapped for use in a notification.
    fun activityPendingIntent(ctx: Context, requestCode: Int, route: String?, action: String? = null): PendingIntent =
        PendingIntent.getActivity(
            ctx,
            requestCode,
            mainIntent(ctx, route, action, fromBackground = true),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    // Shows the call screen (Android allows this because the call service is running).
    fun showCallUi(ctx: Context, route: String) {
        if (MainActivity.isInForeground) return
        startSafely(ctx, mainIntent(ctx, route))
    }

    // Shows our full-screen WhatsApp call screen, or a full-screen notification if Android blocks it.
    fun showWhatsAppCallUi(ctx: Context, callerTitle: String) {
        if (MainActivity.isInForeground) return
        if (Settings.canDrawOverlays(ctx) && startSafely(ctx, mainIntent(ctx, LaunchRoutes.INCOMING_CALL))) return
        NotificationHelper.showIncomingWhatsAppCall(ctx, callerTitle)
    }

    // Shows the missed-call summary screen, or a notification the user can tap if Android blocks it.
    fun showMissedSummary(ctx: Context, count: Int) {
        if (MainActivity.isInForeground) {
            NavigationHub.post(mapOf("route" to LaunchRoutes.MISSED_CALLS, "fromBackground" to false))
            return
        }
        val intent = mainIntent(ctx, LaunchRoutes.MISSED_CALLS, fromBackground = true)
        if (Settings.canDrawOverlays(ctx) && startSafely(ctx, intent)) return
        NotificationHelper.showMissedPrompt(ctx, count)
    }

    private fun startSafely(ctx: Context, intent: Intent): Boolean = try {
        ctx.startActivity(intent)
        true
    } catch (e: Exception) {
        Log.w(TAG, "Could not open the app screen", e)
        false
    }
}
