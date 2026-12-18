package com.visioapps.calloud.util

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.visioapps.calloud.R
import com.visioapps.calloud.bridge.LaunchRoutes
import com.visioapps.calloud.telecom.CallActionReceiver

// Creates and shows all of the app's notifications.
object NotificationHelper {
    // The logo's purple, used to tint the small notification icon.
    private const val BRAND_COLOR = 0xFF6A2BD9.toInt()

    // Size of the app logo picture shown in the notification (in dp).
    private const val LOGO_SIZE_DP = 64

    // Our logo drawn once into a picture; some phones (e.g. vivo) otherwise show an old cached app icon.
    @Volatile private var logo: Bitmap? = null

    private const val CHANNEL_INCOMING = "incoming_calls"
    private const val CHANNEL_ONGOING = "ongoing_calls"
    private const val CHANNEL_MISSED = "missed_calls"
    const val ID_INCOMING_PHONE = 1001
    const val ID_ONGOING = 1002
    const val ID_INCOMING_WHATSAPP = 1003
    const val ID_MISSED_PROMPT = 1004

    // Registers notification categories with Android (safe to call many times).
    fun createChannels(ctx: Context) {
        val manager = ctx.getSystemService(NotificationManager::class.java) ?: return
        val incoming = NotificationChannel(CHANNEL_INCOMING, "Incoming calls", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "Full-screen alerts for incoming phone and WhatsApp calls"
            setSound(null, null)
            enableVibration(false)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        val ongoing = NotificationChannel(CHANNEL_ONGOING, "Ongoing calls", NotificationManager.IMPORTANCE_LOW).apply {
            description = "Shows the current call"
        }
        val missed = NotificationChannel(CHANNEL_MISSED, "Missed calls", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "Missed-call summary"
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        manager.createNotificationChannels(listOf(incoming, ongoing, missed))
    }

    // Incoming phone call alert that also opens the full-screen call screen on the lock screen.
    // fullScreen = false (the user hid the call screen): a pop-up banner with Answer / Decline only, which never
    // opens the call screen by itself.
    // fullScreen opens the call screen straight away; silenced drops the Silence button;
    // alertAgain posts it as new so Android pops the banner up again.
    fun showIncomingPhoneCall(
        ctx: Context,
        caller: String,
        fullScreen: Boolean = true,
        silenced: Boolean = false,
        alertAgain: Boolean = !fullScreen,
    ) {
        val open = Launcher.activityPendingIntent(ctx, 10, LaunchRoutes.INCOMING_CALL)
        val answer = Launcher.activityPendingIntent(ctx, 11, LaunchRoutes.INCOMING_CALL, LaunchRoutes.ACTION_ANSWER)
        val decline = CallActionReceiver.pendingIntent(ctx, CallActionReceiver.ACTION_DECLINE, 12)
        val silence = CallActionReceiver.pendingIntent(ctx, CallActionReceiver.ACTION_SILENCE, 13)
        if (alertAgain) cancel(ctx, ID_INCOMING_PHONE)
        val builder = NotificationCompat.Builder(ctx, CHANNEL_INCOMING)
            .setSmallIcon(R.drawable.ic_stat_call)
            .setColor(BRAND_COLOR)
            .setLargeIcon(logo(ctx))
            .setContentTitle(caller)
            .setContentText(if (silenced) "Incoming phone call · Silenced" else "Incoming phone call")
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(open)
            .addAction(0, "Decline", decline)
        if (!silenced) builder.addAction(0, "Silence", silence)
        builder.addAction(0, "Answer", answer)
        if (fullScreen) builder.setFullScreenIntent(open, true)
        post(ctx, ID_INCOMING_PHONE, builder.build())
    }

    // Fallback for WhatsApp calls when Android does not allow opening our screen directly.
    fun showIncomingWhatsAppCall(ctx: Context, caller: String) {
        val fullScreen = Launcher.activityPendingIntent(ctx, 20, LaunchRoutes.INCOMING_CALL)
        val answer = Launcher.activityPendingIntent(ctx, 21, LaunchRoutes.INCOMING_CALL, LaunchRoutes.ACTION_ANSWER)
        val decline = CallActionReceiver.pendingIntent(ctx, CallActionReceiver.ACTION_WHATSAPP_DECLINE, 22)
        val notification = NotificationCompat.Builder(ctx, CHANNEL_INCOMING)
            .setSmallIcon(R.drawable.ic_stat_call)
            .setColor(BRAND_COLOR)
            .setLargeIcon(logo(ctx))
            .setContentTitle(caller)
            .setContentText("Incoming WhatsApp call")
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(fullScreen)
            .setFullScreenIntent(fullScreen, true)
            .addAction(0, "Decline", decline)
            .addAction(0, "Answer", answer)
            .build()
        post(ctx, ID_INCOMING_WHATSAPP, notification)
    }

    // Status-bar notification for the current call with a Hang up button.
    fun showOngoingCall(ctx: Context, caller: String, status: String, connectedAt: Long) {
        val open = Launcher.activityPendingIntent(ctx, 30, LaunchRoutes.ONGOING_CALL)
        val hangup = CallActionReceiver.pendingIntent(ctx, CallActionReceiver.ACTION_HANGUP, 31)
        val builder = NotificationCompat.Builder(ctx, CHANNEL_ONGOING)
            .setSmallIcon(R.drawable.ic_stat_call)
            .setColor(BRAND_COLOR)
            .setLargeIcon(logo(ctx))
            .setContentTitle(caller)
            .setContentText(status)
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(open)
            .addAction(0, "Hang up", hangup)
        if (connectedAt > 0) builder.setWhen(connectedAt).setUsesChronometer(true).setShowWhen(true)
        post(ctx, ID_ONGOING, builder.build())
    }

    // Tap-to-open notification used when the summary cannot pop up by itself.
    fun showMissedPrompt(ctx: Context, count: Int) {
        val open = Launcher.activityPendingIntent(ctx, 40, LaunchRoutes.MISSED_CALLS)
        val text = if (count == 1) "You missed 1 call" else "You missed $count calls"
        val notification = NotificationCompat.Builder(ctx, CHANNEL_MISSED)
            .setSmallIcon(R.drawable.ic_stat_call)
            .setColor(BRAND_COLOR)
            .setLargeIcon(logo(ctx))
            .setContentTitle("Missed calls")
            .setContentText("$text. Tap to see them.")
            .setCategory(NotificationCompat.CATEGORY_MISSED_CALL)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(open)
            .setFullScreenIntent(open, true)
            .build()
        post(ctx, ID_MISSED_PROMPT, notification)
    }

    // The app logo as a picture, or null if it cannot be drawn (the notification then simply has no picture).
    private fun logo(ctx: Context): Bitmap? {
        logo?.let { return it }
        return try {
            val drawable = ContextCompat.getDrawable(ctx, R.mipmap.ic_launcher) ?: return null
            val size = (LOGO_SIZE_DP * ctx.resources.displayMetrics.density).toInt()
            val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            drawable.setBounds(0, 0, size, size)
            drawable.draw(Canvas(bitmap))
            bitmap.also { logo = it }
        } catch (e: Exception) {
            Log.w("NotificationHelper", "Could not draw the app logo", e)
            null
        }
    }

    fun cancel(ctx: Context, id: Int) {
        NotificationManagerCompat.from(ctx).cancel(id)
    }

    @SuppressLint("MissingPermission")
    private fun post(ctx: Context, id: Int, notification: Notification) {
        try {
            NotificationManagerCompat.from(ctx).notify(id, notification)
        } catch (e: SecurityException) {
            Log.w("NotificationHelper", "Notification permission missing", e)
        }
    }
}
