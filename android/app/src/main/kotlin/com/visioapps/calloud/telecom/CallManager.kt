package com.visioapps.calloud.telecom

import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.telecom.Call
import android.telecom.CallAudioState
import android.telecom.Connection
import android.telecom.DisconnectCause
import android.telecom.InCallService
import android.telecom.PhoneAccountHandle
import android.telecom.TelecomManager
import android.telecom.VideoProfile
import android.util.Log
import com.visioapps.calloud.bridge.CallStateHub
import com.visioapps.calloud.bridge.LaunchRoutes
import com.visioapps.calloud.data.BlockedNumbers
import com.visioapps.calloud.data.ContactsReader
import com.visioapps.calloud.missed.MissedCallPresenter
import com.visioapps.calloud.missed.MissedCallStore
import com.visioapps.calloud.util.Launcher
import com.visioapps.calloud.util.NotificationHelper

// Keeps track of every phone call Android hands to the app and carries out call actions.
@Suppress("DEPRECATION")
object CallManager {

    private const val TAG = "CallManager"
    const val NAME_SOURCE_CONTACT = "contact"
    const val NAME_SOURCE_OPERATOR = "operator"
    const val NAME_SOURCE_UNKNOWN = "unknown"
    private const val ENDED_DISPLAY_MS = 1500L
    // A finished call that Android never reports as removed is cleared by us after this long.
    private const val REMOVAL_FALLBACK_MS = 3_000L
    // A keypad tone lasts as long as the key is held (like the phone's own keypad), but never shorter than this,
    // so even a quick tap is long enough for the network (e.g. # to skip an operator's pre-call message).
    private const val DTMF_MIN_MS = 250L
    // Safety limit: a tone stops by itself after this long if the key-up never arrives.
    private const val DTMF_MAX_MS = 5_000L
    // Android echoes our own "silence" request back as a volume-key press; ignore it for this long.
    private const val SILENCE_ECHO_MS = 2_000L
    // A merge normally finishes within a few seconds; after this long we stop showing "Merging…".
    private const val MERGE_WAIT_MS = 15_000L

    // Extra facts we remember about each call.
    private class TrackedCall(val id: String, val call: Call, val isIncoming: Boolean) {
        var name: String? = null
        var nameSource: String = NAME_SOURCE_UNKNOWN
        var everConnected = false
        var rejectedByUser = false
        var missedRecorded = false
        var callback: Call.Callback? = null
        // The user stopped the ringtone; the call still rings quietly until answered, declined or missed.
        var silenced = false
        // The user hid the call screen, so only the pop-up banner is shown for this call.
        var bannerOnly = false
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val tracked = LinkedHashMap<Call, TrackedCall>()
    private val selfManagedCalls = LinkedHashSet<Call>()
    private val endedCalls = LinkedHashMap<String, Map<String, Any?>>()
    private var service: InCallService? = null
    private var appContext: Context? = null
    private var audioState: CallAudioState? = null
    private var idCounter = 0
    private var notifiedRingingId: String? = null
    private var notifiedOngoingKey: String? = null
    private var missedWaitingForPresentation = false

    // When the merge was requested (0 = not merging); repeated Merge taps are ignored meanwhile.
    private var mergingSince = 0L

    // The call a keypad tone is playing on right now, and when it started.
    private var dtmfCall: Call? = null
    private var dtmfStartedAt = 0L
    private val stopDtmfRunnable = Runnable { stopDtmfNow() }

    fun attachService(s: InCallService) {
        service = s
        appContext = s.applicationContext
    }

    fun detachService(s: InCallService) {
        if (service === s) {
            service = null
            audioState = null
        }
    }

    // True while at least one real phone call exists.
    fun hasCalls(): Boolean = tracked.isNotEmpty()

    // True while an app call (e.g. WhatsApp) is connected through Android's phone system.
    fun hasActiveSelfManagedCall(): Boolean = selfManagedCalls.any { stateOf(it) == Call.STATE_ACTIVE }

    // Id of the phone call that is ringing right now, if any.
    fun ringingCallId(): String? = tracked.values.firstOrNull { stateOf(it.call) == Call.STATE_RINGING }?.id

    // ---------------------------------------------------------------- Android events

    // A new call (incoming or outgoing) has started.
    fun onCallAdded(ctx: Context, call: Call) {
        appContext = ctx.applicationContext
        if (call.details.hasProperty(Call.Details.PROPERTY_SELF_MANAGED)) {
            // App calls (e.g. WhatsApp) keep their own screens; we only remember them.
            selfManagedCalls.add(call)
            return
        }

        val state = stateOf(call)
        val number = numberOf(call)
        if (state == Call.STATE_RINGING && !number.isNullOrBlank() && BlockedNumbers.isBlocked(ctx, number)) {
            // Safety net: the system normally blocks these before they reach us.
            call.reject(false, null)
            return
        }

        val isIncoming = state == Call.STATE_RINGING ||
            (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                call.details.callDirection == Call.Details.DIRECTION_INCOMING)
        val trackedCall = TrackedCall("call_${++idCounter}", call, isIncoming)
        resolveName(ctx, trackedCall)
        if (state == Call.STATE_ACTIVE) trackedCall.everConnected = true

        val callback = object : Call.Callback() {
            override fun onStateChanged(call: Call, state: Int) = onCallStateChanged(trackedCall, state)
            override fun onDetailsChanged(call: Call, details: Call.Details) {
                if (trackedCall.nameSource == NAME_SOURCE_UNKNOWN) resolveName(ctx, trackedCall)
                onCallsChanged()
            }
            override fun onConferenceableCallsChanged(call: Call, calls: MutableList<Call>) = onCallsChanged()
            override fun onChildrenChanged(call: Call, children: MutableList<Call>) = onCallsChanged()
            override fun onParentChanged(call: Call, parent: Call?) {
                if (parent != null) mergingSince = 0L
                onCallsChanged()
            }
            override fun onConnectionEvent(call: Call, event: String, extras: Bundle?) {
                when (event) {
                    Connection.EVENT_MERGE_START -> if (mergingSince == 0L) mergingSince = SystemClock.elapsedRealtime()
                    Connection.EVENT_MERGE_COMPLETE, Connection.EVENT_CALL_MERGE_FAILED -> mergingSince = 0L
                    else -> return
                }
                Log.i(TAG, "Merge event $event")
                onCallsChanged()
            }
        }
        trackedCall.callback = callback
        call.registerCallback(callback, mainHandler)
        tracked[call] = trackedCall

        onCallsChanged()
        val route = if (state == Call.STATE_RINGING) LaunchRoutes.INCOMING_CALL else LaunchRoutes.ONGOING_CALL
        Launcher.showCallUi(ctx, route)
    }

    // A call has fully finished and Android no longer tracks it.
    fun onCallRemoved(ctx: Context, call: Call) {
        if (selfManagedCalls.remove(call)) return
        val trackedCall = tracked.remove(call) ?: return
        trackedCall.callback?.let { call.unregisterCallback(it) }
        // A keypad tone still waiting to stop belongs to a call that is gone.
        if (dtmfCall === call) {
            mainHandler.removeCallbacks(stopDtmfRunnable)
            dtmfCall = null
        }
        recordMissedIfNeeded(ctx, trackedCall)
        if (trackedCall.everConnected || !trackedCall.isIncoming) showEndedBriefly(trackedCall)
        onCallsChanged()
        if (tracked.isEmpty() && missedWaitingForPresentation) {
            missedWaitingForPresentation = false
            MissedCallPresenter.onMissedCallRecorded(ctx)
        }
    }

    // Speaker / earpiece / mute status changed.
    fun onAudioStateChanged(ctx: Context, state: CallAudioState?) {
        audioState = state
        appContext = ctx.applicationContext
        onCallsChanged()
    }

    private fun onCallStateChanged(trackedCall: TrackedCall, state: Int) {
        if (state == Call.STATE_ACTIVE) trackedCall.everConnected = true
        if (state == Call.STATE_DISCONNECTED) {
            appContext?.let { recordMissedIfNeeded(it, trackedCall) }
            scheduleRemovalFallback(trackedCall.call)
        }
        onCallsChanged()
    }

    // Safety net: Android can skip "call removed" when the app is busy starting up as a call ends,
    // so a finished call is cleared here too and the screen never stays stuck on "Call ended".
    private fun scheduleRemovalFallback(call: Call) {
        mainHandler.postDelayed({
            val ctx = appContext
            if (ctx != null && tracked.containsKey(call)) onCallRemoved(ctx, call)
        }, REMOVAL_FALLBACK_MS)
    }

    // Android let go of the call service, so the calls it gave us are finished for this app: forget them all.
    fun onServiceUnbound(ctx: Context) {
        selfManagedCalls.clear()
        for ((call, trackedCall) in tracked.entries.toList()) {
            // A call that is still going moved to another screen (e.g. car mode); it is not a missed call.
            if (stateOf(call) != Call.STATE_DISCONNECTED) trackedCall.missedRecorded = true
            onCallRemoved(ctx, call)
        }
    }

    // ---------------------------------------------------------------- actions from the UI

    // Starts a new outgoing call through Android's phone system.
    fun placeCall(ctx: Context, number: String) {
        val telecom = ctx.getSystemService(TelecomManager::class.java)
        telecom.placeCall(Uri.fromParts("tel", number, null), Bundle())
    }

    fun answer(id: String): Boolean {
        val t = find(id) ?: return false
        if (stateOf(t.call) != Call.STATE_RINGING) return false
        t.call.answer(VideoProfile.STATE_AUDIO_ONLY)
        return true
    }

    fun reject(id: String): Boolean {
        val t = find(id) ?: return false
        t.rejectedByUser = true
        t.call.reject(false, null)
        return true
    }

    // Declines the call and texts the caller (Android's phone system sends the SMS from the call's SIM).
    fun rejectWithMessage(id: String, message: String): Boolean {
        val t = find(id) ?: return false
        if (message.isBlank()) return reject(id)
        t.rejectedByUser = true
        t.call.reject(true, message)
        return true
    }

    // The user hid the incoming screen: the call keeps ringing, with a pop-up banner to answer or decline.
    fun onIncomingScreenHidden(ctx: Context, showBanner: Boolean) {
        val ringing = tracked.values.firstOrNull { stateOf(it.call) == Call.STATE_RINGING } ?: return
        if (!showBanner) return
        ringing.bannerOnly = true
        NotificationHelper.showIncomingPhoneCall(ctx, displayName(ringing), fullScreen = false, silenced = ringing.silenced)
    }

    // Stops the ringtone only; the call keeps ringing quietly so it can still be answered or declined.
    fun silenceRinging(ctx: Context): Boolean {
        val ringing = tracked.values.firstOrNull { stateOf(it.call) == Call.STATE_RINGING } ?: return false
        if (ringing.silenced) return true
        ringing.silenced = true
        HardwareKeyAnswer.ignoreSilenceRequestsFor(SILENCE_ECHO_MS)
        try {
            ctx.getSystemService(TelecomManager::class.java)?.silenceRinger()
        } catch (e: SecurityException) {
            Log.w(TAG, "Android refused to silence the ringer", e)
        }
        // Update the notification in place (no new alert) so its Silence button goes away.
        NotificationHelper.showIncomingPhoneCall(
            ctx,
            displayName(ringing),
            fullScreen = !ringing.bannerOnly,
            silenced = true,
            alertAgain = false,
        )
        CallStateHub.publish()
        return true
    }

    // Ends a call (or declines it if it is still ringing).
    fun hangup(id: String): Boolean {
        val t = find(id) ?: return false
        if (stateOf(t.call) == Call.STATE_RINGING) return reject(id)
        t.call.disconnect()
        return true
    }

    // Ends the call shown in the status bar notification.
    fun hangupForeground(): Boolean {
        val target = topLevel().firstOrNull { stateOf(it.call) == Call.STATE_ACTIVE }
            ?: topLevel().firstOrNull { stateOf(it.call) != Call.STATE_RINGING }
            ?: return false
        target.call.disconnect()
        return true
    }

    // Call waiting: ends the current call(s) first and then answers the new one.
    fun endOthersAndAnswer(id: String): Boolean {
        val ringing = find(id) ?: return false
        topLevel().filter { it !== ringing && stateOf(it.call) != Call.STATE_RINGING }
            .forEach { it.call.disconnect() }
        mainHandler.postDelayed({ answer(id) }, 400)
        return true
    }

    // Hold and Resume only hold or resume the call; the microphone is left exactly as the user set it.
    fun setHold(id: String, hold: Boolean): Boolean {
        val t = find(id) ?: return false
        if (hold) t.call.hold() else t.call.unhold()
        Log.i(TAG, "${if (hold) "Hold" else "Resume"} ${t.id} (conference: ${t.call.children.isNotEmpty()})")
        return true
    }

    // The Mute button: only the user switches the microphone off or on.
    fun setMuted(muted: Boolean): Boolean {
        val s = service ?: return false
        s.setMuted(muted)
        return true
    }

    // Moves call audio to the speaker, Bluetooth or back to the earpiece.
    fun setAudioRoute(route: String): Boolean {
        val s = service ?: return false
        val target = when (route) {
            "speaker" -> CallAudioState.ROUTE_SPEAKER
            "bluetooth" -> CallAudioState.ROUTE_BLUETOOTH
            else -> CallAudioState.ROUTE_WIRED_OR_EARPIECE
        }
        s.setAudioRoute(target)
        return true
    }

    // A key was pressed on the call keypad: the tone starts now and plays until the key is let go (stopDtmf),
    // exactly like the phone's own keypad. Sent to the active call, or to a call still ringing out
    // (e.g. # to skip the operator's pre-call message, which plays before the call connects).
    fun startDtmf(digit: Char): Boolean {
        val target = topLevel().firstOrNull { stateOf(it.call) == Call.STATE_ACTIVE }
            ?: topLevel().firstOrNull { stateOf(it.call) == Call.STATE_DIALING || stateOf(it.call) == Call.STATE_CONNECTING }
            ?: return false
        // A new key ends the previous tone first.
        stopDtmfNow()
        target.call.playDtmfTone(digit)
        dtmfCall = target.call
        dtmfStartedAt = SystemClock.elapsedRealtime()
        mainHandler.postDelayed(stopDtmfRunnable, DTMF_MAX_MS)
        Log.i(TAG, "Keypad tone started (call ${target.id}, state ${stateOf(target.call)})")
        return true
    }

    // The key was let go: the tone stops, but only once it has played for the shortest tone length.
    fun stopDtmf(): Boolean {
        if (dtmfCall == null) return true
        mainHandler.removeCallbacks(stopDtmfRunnable)
        val heldFor = SystemClock.elapsedRealtime() - dtmfStartedAt
        mainHandler.postDelayed(stopDtmfRunnable, (DTMF_MIN_MS - heldFor).coerceAtLeast(0L))
        return true
    }

    // A single tap: a tone of the shortest length.
    fun playDtmf(digit: Char): Boolean = startDtmf(digit) && stopDtmf()

    private fun stopDtmfNow() {
        mainHandler.removeCallbacks(stopDtmfRunnable)
        val call = dtmfCall ?: return
        dtmfCall = null
        call.stopDtmfTone()
    }

    // Joins the active call and the held call into one conference call.
    // Repeated taps while a merge is already under way are ignored (the network can take several seconds).
    fun merge(): Boolean {
        if (mergingSince != 0L) return true
        val active = topLevel().firstOrNull { stateOf(it.call) == Call.STATE_ACTIVE } ?: return false
        if (active.call.details.can(Call.Details.CAPABILITY_MERGE_CONFERENCE)) {
            active.call.mergeConference()
            startMerging()
            return true
        }
        val other = active.call.conferenceableCalls.firstOrNull()
            ?: topLevel().firstOrNull { it !== active && stateOf(it.call) == Call.STATE_HOLDING }?.call
            ?: return false
        active.call.conference(other)
        startMerging()
        return true
    }

    private fun startMerging() {
        val started = SystemClock.elapsedRealtime()
        mergingSince = started
        mainHandler.postDelayed({
            if (mergingSince == started) {
                mergingSince = 0L
                onCallsChanged()
            }
        }, MERGE_WAIT_MS)
        onCallsChanged()
    }

    // Switches between the active call and the call on hold.
    fun swap(): Boolean {
        val active = topLevel().firstOrNull { stateOf(it.call) == Call.STATE_ACTIVE }
        if (active != null && active.call.details.can(Call.Details.CAPABILITY_SWAP_CONFERENCE)) {
            active.call.swapConference()
            return true
        }
        val held = topLevel().firstOrNull { stateOf(it.call) == Call.STATE_HOLDING } ?: return false
        held.call.unhold()
        return true
    }

    // Dual SIM: continues an outgoing call with the SIM the user picked.
    fun selectPhoneAccount(id: String, accountId: String): Boolean {
        val t = find(id) ?: return false
        val handle = availableAccounts(t.call).firstOrNull { it.id == accountId } ?: return false
        t.call.phoneAccountSelected(handle, false)
        return true
    }

    // Answers a ringing app call (e.g. WhatsApp) that Android's phone system also knows about.
    fun answerSelfManaged(packages: Set<String>): Boolean {
        val call = selfManagedRinging(packages) ?: return false
        call.answer(VideoProfile.STATE_AUDIO_ONLY)
        return true
    }

    // Declines a ringing app call (e.g. WhatsApp) through Android's phone system.
    fun rejectSelfManaged(packages: Set<String>): Boolean {
        val call = selfManagedRinging(packages) ?: return false
        call.reject(false, null)
        return true
    }

    // ---------------------------------------------------------------- data for Flutter

    // All visible calls as maps for Flutter (conference members are folded into their conference).
    fun callMaps(): List<Map<String, Any?>> = topLevel().map { toMap(it) } + endedCalls.values

    // Mute and speaker status as a map for Flutter.
    fun audioMap(): Map<String, Any?> {
        val state = audioState ?: service?.callAudioState
        val mask = state?.supportedRouteMask ?: 0
        return mapOf(
            "muted" to (state?.isMuted ?: false),
            "route" to routeName(state?.route ?: CallAudioState.ROUTE_EARPIECE),
            "supportsBluetooth" to (mask and CallAudioState.ROUTE_BLUETOOTH != 0),
        )
    }

    // ---------------------------------------------------------------- helpers

    private fun topLevel(): List<TrackedCall> = tracked.values.filter { it.call.parent == null }

    private fun find(id: String): TrackedCall? = tracked.values.firstOrNull { it.id == id }

    private fun selfManagedRinging(packages: Set<String>): Call? = selfManagedCalls.firstOrNull {
        stateOf(it) == Call.STATE_RINGING &&
            it.details.accountHandle?.componentName?.packageName in packages
    }

    fun stateOf(call: Call): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) call.details.state else call.state

    private fun numberOf(call: Call): String? = call.details.handle?.schemeSpecificPart

    // Finds the best name: saved contact first, then the operator's caller ID, otherwise unknown.
    private fun resolveName(ctx: Context, t: TrackedCall) {
        val details = t.call.details
        var contactName = ContactsReader.findName(ctx, numberOf(t.call))
        if (contactName.isNullOrBlank() && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            contactName = details.contactDisplayName
        }
        if (!contactName.isNullOrBlank()) {
            t.name = contactName
            t.nameSource = NAME_SOURCE_CONTACT
            return
        }
        val operatorName = details.callerDisplayName
        if (!operatorName.isNullOrBlank() &&
            details.callerDisplayNamePresentation == TelecomManager.PRESENTATION_ALLOWED
        ) {
            t.name = operatorName
            t.nameSource = NAME_SOURCE_OPERATOR
        } else {
            t.name = null
            t.nameSource = NAME_SOURCE_UNKNOWN
        }
    }

    // Saves the call to the missed-call list when an incoming call ended without being answered.
    private fun recordMissedIfNeeded(ctx: Context, t: TrackedCall) {
        if (!t.isIncoming || t.everConnected || t.rejectedByUser || t.missedRecorded) return
        val code = t.call.details.disconnectCause?.code ?: DisconnectCause.UNKNOWN
        if (code == DisconnectCause.REJECTED ||
            code == DisconnectCause.ANSWERED_ELSEWHERE ||
            code == DisconnectCause.CALL_PULLED
        ) return
        if (stateOf(t.call) != Call.STATE_DISCONNECTED && tracked.containsKey(t.call)) return
        t.missedRecorded = true
        MissedCallStore.addPhoneCall(ctx, t.name, numberOf(t.call))
        missedWaitingForPresentation = true
    }

    // Keeps a finished call on screen for a moment so the user sees "Call ended".
    private fun showEndedBriefly(t: TrackedCall) {
        val map = toMap(t).toMutableMap()
        map["state"] = "disconnected"
        endedCalls[t.id] = map
        mainHandler.postDelayed({
            endedCalls.remove(t.id)
            CallStateHub.publish()
        }, ENDED_DISPLAY_MS)
    }

    // Refreshes notifications, the proximity sensor and the Flutter UI after any change.
    private fun onCallsChanged() {
        // A merge is over once only one call is left (or none).
        if (mergingSince != 0L && topLevel().count { stateOf(it.call) != Call.STATE_DISCONNECTED } <= 1) mergingSince = 0L
        appContext?.let { ctx ->
            updateNotifications(ctx)
            ProximityHelper.update(ctx, shouldUseProximity())
        }
        CallStateHub.publish()
    }

    private fun shouldUseProximity(): Boolean {
        val route = (audioState ?: service?.callAudioState)?.route ?: CallAudioState.ROUTE_EARPIECE
        if (route != CallAudioState.ROUTE_EARPIECE) return false
        return topLevel().any {
            val s = stateOf(it.call)
            s == Call.STATE_ACTIVE || s == Call.STATE_DIALING || s == Call.STATE_CONNECTING
        }
    }

    private fun updateNotifications(ctx: Context) {
        val ringing = tracked.values.firstOrNull { stateOf(it.call) == Call.STATE_RINGING }
        if (ringing != null) {
            if (notifiedRingingId != ringing.id) {
                NotificationHelper.showIncomingPhoneCall(ctx, displayName(ringing))
                notifiedRingingId = ringing.id
            }
        } else if (notifiedRingingId != null) {
            NotificationHelper.cancel(ctx, NotificationHelper.ID_INCOMING_PHONE)
            notifiedRingingId = null
        }

        val ongoing = topLevel().firstOrNull { stateOf(it.call) == Call.STATE_ACTIVE }
            ?: topLevel().firstOrNull { stateOf(it.call) != Call.STATE_RINGING }
        if (ongoing != null) {
            val state = stateOf(ongoing.call)
            val key = "${ongoing.id}:$state:${topLevel().size}"
            if (key != notifiedOngoingKey) {
                NotificationHelper.showOngoingCall(
                    ctx,
                    displayName(ongoing),
                    if (state == Call.STATE_HOLDING) "On hold" else if (state == Call.STATE_ACTIVE) "Ongoing call" else "Calling…",
                    ongoing.call.details.connectTimeMillis,
                )
                notifiedOngoingKey = key
            }
        } else if (notifiedOngoingKey != null) {
            NotificationHelper.cancel(ctx, NotificationHelper.ID_ONGOING)
            notifiedOngoingKey = null
        }
    }

    private fun displayName(t: TrackedCall): String =
        t.name ?: numberOf(t.call)?.takeIf { it.isNotBlank() } ?: "Unknown"

    private fun toMap(t: TrackedCall): Map<String, Any?> {
        val d = t.call.details
        val isConference = d.hasProperty(Call.Details.PROPERTY_CONFERENCE) || t.call.children.isNotEmpty()
        val state = stateOf(t.call)
        return mapOf(
            "id" to t.id,
            "number" to if (isConference) "" else numberOf(t.call).orEmpty(),
            "name" to if (isConference) null else t.name,
            "nameSource" to t.nameSource,
            "state" to stateName(state),
            "isIncoming" to t.isIncoming,
            "isConference" to isConference,
            "conferenceSize" to t.call.children.size,
            "connectTimeMillis" to d.connectTimeMillis,
            "canHold" to (d.can(Call.Details.CAPABILITY_HOLD) || d.can(Call.Details.CAPABILITY_SUPPORT_HOLD)),
            "canMerge" to (d.can(Call.Details.CAPABILITY_MERGE_CONFERENCE) || t.call.conferenceableCalls.isNotEmpty()),
            "canSwap" to d.can(Call.Details.CAPABILITY_SWAP_CONFERENCE),
            "isMerging" to (mergingSince != 0L),
            "isPrivate" to (t.isIncoming && d.handlePresentation != TelecomManager.PRESENTATION_ALLOWED),
            "isSilenced" to t.silenced,
            "accounts" to if (state == Call.STATE_SELECT_PHONE_ACCOUNT) accountMaps(t.call) else emptyList(),
        )
    }

    private fun availableAccounts(call: Call): List<PhoneAccountHandle> {
        val fromIntent = call.details.intentExtras?.getParcelableArrayList<PhoneAccountHandle>(Call.AVAILABLE_PHONE_ACCOUNTS)
        val fromExtras = call.details.extras?.getParcelableArrayList<PhoneAccountHandle>(Call.AVAILABLE_PHONE_ACCOUNTS)
        if (!fromIntent.isNullOrEmpty()) return fromIntent
        if (!fromExtras.isNullOrEmpty()) return fromExtras
        val ctx = appContext ?: return emptyList()
        return try {
            ctx.getSystemService(TelecomManager::class.java).callCapablePhoneAccounts
        } catch (e: SecurityException) {
            Log.w(TAG, "No permission to read SIM accounts", e)
            emptyList()
        }
    }

    private fun accountMaps(call: Call): List<Map<String, Any?>> {
        val telecom = appContext?.getSystemService(TelecomManager::class.java)
        return availableAccounts(call).mapIndexed { index, handle ->
            val label = try {
                telecom?.getPhoneAccount(handle)?.label?.toString()
            } catch (e: SecurityException) {
                null
            }
            mapOf("id" to handle.id, "label" to (label?.takeIf { it.isNotBlank() } ?: "SIM ${index + 1}"))
        }
    }

    private fun stateName(state: Int): String = when (state) {
        Call.STATE_RINGING, Call.STATE_SIMULATED_RINGING -> "ringing"
        Call.STATE_DIALING -> "dialing"
        Call.STATE_CONNECTING, Call.STATE_NEW, Call.STATE_PULLING_CALL, Call.STATE_AUDIO_PROCESSING -> "connecting"
        Call.STATE_ACTIVE -> "active"
        Call.STATE_HOLDING -> "holding"
        Call.STATE_DISCONNECTING -> "disconnecting"
        Call.STATE_DISCONNECTED -> "disconnected"
        Call.STATE_SELECT_PHONE_ACCOUNT -> "select_account"
        else -> "connecting"
    }

    private fun routeName(route: Int): String = when (route) {
        CallAudioState.ROUTE_SPEAKER -> "speaker"
        CallAudioState.ROUTE_BLUETOOTH -> "bluetooth"
        CallAudioState.ROUTE_WIRED_HEADSET -> "wired"
        else -> "earpiece"
    }
}
