package com.visioapps.calloud.whatsapp

import android.util.Log
import android.app.PendingIntent
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.service.notification.StatusBarNotification
import com.visioapps.calloud.bridge.CallStateHub
import com.visioapps.calloud.missed.MissedCallPresenter
import com.visioapps.calloud.missed.MissedCallStore
import com.visioapps.calloud.telecom.CallManager
import com.visioapps.calloud.util.Launcher
import com.visioapps.calloud.util.NotificationHelper
import com.visioapps.calloud.util.PendingIntentSender

// Tracks the ringing WhatsApp call, answers/declines it, and records missed WhatsApp calls.
object WhatsAppCallManager {

    // Both WhatsApp and WhatsApp Business are supported.
    val PACKAGES = setOf("com.whatsapp", "com.whatsapp.w4b")

    private const val TAG = "WhatsAppCall"
    private const val FIRST_SHOW_DELAY_MS = 700L
    // While WhatsApp rings, our screen is put back on top every second (WhatsApp may open its own screen late).
    private const val KEEP_ON_TOP_INTERVAL_MS = 1000L
    private const val KEEP_ON_TOP_MAX_MS = 60_000L
    private const val MISSED_CHECK_DELAY_MS = 2500L
    // A WhatsApp call that starts this soon after one stopped ringing is that call being answered, not a new one.
    private const val ANSWER_LINK_MS = 10_000L

    // The WhatsApp call that is ringing right now.
    private class Ringing(
        val key: String,
        val id: String,
        val packageName: String,
        var name: String?,
        var number: String?,
        var isVideo: Boolean,
        var answerIntent: PendingIntent?,
        var declineIntent: PendingIntent?,
        var contentIntent: PendingIntent?,
        val startedAt: Long,
    ) {
        // The user hid our incoming screen, so it must not be pushed back on top.
        var hidden = false
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var ringing: Ringing? = null
    private val handledKeys = HashMap<String, String>()
    private val ongoingKeys = HashSet<String>()
    private val recordedMissedKeys = HashSet<String>()
    private var lastNewOngoingAt = 0L
    private var lastRingingEndedAt = 0L
    private var idCounter = 0

    fun isRinging(): Boolean = ringing != null

    // True while a WhatsApp call is in progress (its "ongoing call" notification is showing).
    fun isInCall(): Boolean = ongoingKeys.isNotEmpty()

    // The ringing WhatsApp call as a map for Flutter (null when nothing rings).
    fun ringingMap(): Map<String, Any?>? = ringing?.let {
        mapOf(
            "id" to it.id,
            "name" to it.name,
            "number" to it.number,
            "isVideo" to it.isVideo,
            "package" to it.packageName,
        )
    }

    // The notification listener connected: pick up a call that is already ringing.
    fun onListenerConnected(ctx: Context, active: Array<StatusBarNotification>) {
        // Start from what is really showing now, so a call that ended while disconnected is not remembered.
        ongoingKeys.clear()
        active.forEach { sbn ->
            val parsed = WhatsAppNotificationParser.parse(sbn) ?: return@forEach
            when (parsed.kind) {
                WhatsAppNotificationParser.Kind.INCOMING -> onIncoming(ctx, sbn, parsed)
                WhatsAppNotificationParser.Kind.ONGOING -> ongoingKeys.add(sbn.key)
                WhatsAppNotificationParser.Kind.MISSED -> recordedMissedKeys.add(sbn.key)
                else -> Unit
            }
        }
    }

    // WhatsApp posted or updated a notification.
    fun onNotificationPosted(ctx: Context, sbn: StatusBarNotification) {
        val parsed = WhatsAppNotificationParser.parse(sbn) ?: return
        if (sbn.notification.category != null) Log.i(TAG, "WhatsApp ${sbn.notification.category} notification read as ${parsed.kind}")
        when (parsed.kind) {
            WhatsAppNotificationParser.Kind.INCOMING -> onIncoming(ctx, sbn, parsed)
            WhatsAppNotificationParser.Kind.ONGOING -> onOngoing(ctx, sbn, parsed)
            WhatsAppNotificationParser.Kind.MISSED -> onMissedNotification(ctx, sbn, parsed)
            WhatsAppNotificationParser.Kind.OTHER -> Unit
        }
    }

    // WhatsApp removed a notification (call answered, declined, or the caller gave up).
    fun onNotificationRemoved(ctx: Context, sbn: StatusBarNotification) {
        // A WhatsApp call just ended: show the missed-call summary now if calls were missed during it.
        if (ongoingKeys.remove(sbn.key) && ongoingKeys.isEmpty()) MissedCallPresenter.onMissedCallRecorded(ctx)
        recordedMissedKeys.remove(sbn.key)
        val handled = handledKeys.remove(sbn.key)
        val current = ringing ?: return
        if (current.key != sbn.key) return

        ringing = null
        lastRingingEndedAt = SystemClock.elapsedRealtime()
        NotificationHelper.cancel(ctx, NotificationHelper.ID_INCOMING_WHATSAPP)
        CallStateHub.publish()
        if (handled != null) return

        // Nobody answered through our screen; if no WhatsApp call started either, it was missed.
        mainHandler.postDelayed({
            if (lastNewOngoingAt < current.startedAt) {
                recordMissed(ctx, current.name, current.number, current.packageName, System.currentTimeMillis())
            }
        }, MISSED_CHECK_DELAY_MS)
    }

    // The user hid our incoming screen: stop bringing it back (WhatsApp's own pop-up still lets them answer).
    fun onIncomingScreenHidden() {
        ringing?.hidden = true
    }

    // Answers the ringing WhatsApp call using WhatsApp's own Answer button.
    fun answer(ctx: Context): Boolean {
        val current = ringing ?: return false
        finishRinging(ctx, current, WhatsAppCallLogStore.ANSWERED)
        var done = current.answerIntent?.let { PendingIntentSender.send(ctx, it) } ?: false
        if (!done) done = CallManager.answerSelfManaged(PACKAGES)
        if (!done) done = current.contentIntent?.let { PendingIntentSender.send(ctx, it) } ?: false
        return done
    }

    // Declines the ringing WhatsApp call using WhatsApp's own Decline button.
    fun decline(ctx: Context): Boolean {
        val current = ringing ?: return false
        finishRinging(ctx, current, WhatsAppCallLogStore.DECLINED)
        var done = current.declineIntent?.let { PendingIntentSender.send(ctx, it) } ?: false
        if (!done) done = CallManager.rejectSelfManaged(PACKAGES)
        return done
    }

    private fun finishRinging(ctx: Context, current: Ringing, outcome: String) {
        handledKeys[current.key] = outcome
        // Keep it in the app's WhatsApp call history (Recents > WhatsApp).
        WhatsAppCallLogStore.add(ctx, current.name, current.number, current.packageName, outcome, System.currentTimeMillis())
        ringing = null
        lastRingingEndedAt = SystemClock.elapsedRealtime()
        NotificationHelper.cancel(ctx, NotificationHelper.ID_INCOMING_WHATSAPP)
        CallStateHub.publish()
    }

    private fun onIncoming(ctx: Context, sbn: StatusBarNotification, parsed: WhatsAppNotificationParser.Parsed) {
        if (handledKeys.containsKey(sbn.key)) return
        val current = ringing
        if (current != null && current.key == sbn.key) {
            // Same call, refreshed notification: keep the newest buttons.
            current.answerIntent = parsed.answerIntent ?: current.answerIntent
            current.declineIntent = parsed.declineIntent ?: current.declineIntent
            current.contentIntent = parsed.contentIntent ?: current.contentIntent
            if (parsed.name != null) current.name = parsed.name
            if (parsed.number != null) current.number = parsed.number
            CallStateHub.publish()
            return
        }

        val newCall = Ringing(
            key = sbn.key,
            id = "wa_${++idCounter}",
            packageName = sbn.packageName,
            name = parsed.name,
            number = parsed.number,
            isVideo = parsed.isVideo,
            answerIntent = parsed.answerIntent,
            declineIntent = parsed.declineIntent,
            contentIntent = parsed.contentIntent,
            startedAt = SystemClock.elapsedRealtime(),
        )
        ringing = newCall
        CallStateHub.publish()

        // Open our screen a moment after WhatsApp's own one, and keep it on top until the call is answered or ends.
        val title = parsed.name ?: parsed.number ?: "Unknown"
        Log.i(TAG, "WhatsApp call ringing from $title")
        mainHandler.postDelayed({ keepOurScreenOnTop(ctx, newCall, title) }, FIRST_SHOW_DELAY_MS)
    }

    // Brings our incoming screen back in front whenever WhatsApp's own screen covers it, for as long as it rings.
    private fun keepOurScreenOnTop(ctx: Context, call: Ringing, title: String) {
        if (ringing !== call || call.hidden) return
        Launcher.showWhatsAppCallUi(ctx, title)
        if (SystemClock.elapsedRealtime() - call.startedAt < KEEP_ON_TOP_MAX_MS) {
            mainHandler.postDelayed({ keepOurScreenOnTop(ctx, call, title) }, KEEP_ON_TOP_INTERVAL_MS)
        }
    }

    private fun onOngoing(ctx: Context, sbn: StatusBarNotification, parsed: WhatsAppNotificationParser.Parsed) {
        val firstCall = ongoingKeys.isEmpty()
        val isNew = ongoingKeys.add(sbn.key)
        if (!isNew) return
        lastNewOngoingAt = SystemClock.elapsedRealtime()
        // A new WhatsApp call started, so the ringing call was answered in WhatsApp itself.
        val answered = ringing
        if (answered != null) {
            finishRinging(ctx, answered, WhatsAppCallLogStore.ANSWERED)
            return
        }
        val startedByUser = firstCall && parsed.isCall && !handledKeys.containsKey(sbn.key) && !justStoppedRinging()
        if (startedByUser) recordOutgoing(ctx, sbn, parsed)
    }

    private fun justStoppedRinging(): Boolean =
        lastRingingEndedAt != 0L && SystemClock.elapsedRealtime() - lastRingingEndedAt < ANSWER_LINK_MS

    // Nothing rang just before, so the user started this WhatsApp call: keep it in the history as outgoing.
    private fun recordOutgoing(ctx: Context, sbn: StatusBarNotification, parsed: WhatsAppNotificationParser.Parsed) {
        if (parsed.name == null && parsed.number == null) return
        Log.i(TAG, "Outgoing WhatsApp call started")
        WhatsAppCallLogStore.add(
            ctx, parsed.name, parsed.number, sbn.packageName, WhatsAppCallLogStore.OUTGOING, System.currentTimeMillis(),
        )
    }

    private fun onMissedNotification(ctx: Context, sbn: StatusBarNotification, parsed: WhatsAppNotificationParser.Parsed) {
        if (!recordedMissedKeys.add(sbn.key)) return
        if (parsed.name == null && parsed.number == null) return
        recordMissed(ctx, parsed.name, parsed.number, sbn.packageName, parsed.postedAt)
    }

    private fun recordMissed(ctx: Context, name: String?, number: String?, packageName: String, at: Long) {
        val added = MissedCallStore.addWhatsAppCall(ctx, name, number, packageName, at)
        if (added) {
            WhatsAppCallLogStore.add(ctx, name, number, packageName, WhatsAppCallLogStore.MISSED, at)
            MissedCallPresenter.onMissedCallRecorded(ctx)
        }
    }
}
