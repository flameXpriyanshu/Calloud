package com.visioapps.calloud.qa

import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.telecom.CallAudioState
import android.telecom.Conference
import android.telecom.Connection
import android.telecom.ConnectionRequest
import android.telecom.ConnectionService
import android.telecom.DisconnectCause
import android.telecom.PhoneAccountHandle
import android.telecom.TelecomManager
import android.util.Log

// DEBUG ONLY: a fake phone line so calls can be tested on a real phone without using the SIM.
class QaConnectionService : ConnectionService() {

    override fun onCreateIncomingConnection(account: PhoneAccountHandle?, request: ConnectionRequest): Connection {
        val extras = request.extras
        val address = extras?.getParcelable<Uri>(TelecomManager.EXTRA_INCOMING_CALL_ADDRESS)
        val connection = QaConnection("in:${address?.schemeSpecificPart}")
        connection.setAddress(address, TelecomManager.PRESENTATION_ALLOWED)
        extras?.getString(QaCommandReceiver.EXTRA_NAME)?.let {
            connection.setCallerDisplayName(it, TelecomManager.PRESENTATION_ALLOWED)
        }
        connection.setRinging()
        QaCalls.add(connection)
        Log.i(TAG, "incoming ringing ${address?.schemeSpecificPart}")
        return connection
    }

    override fun onCreateOutgoingConnection(account: PhoneAccountHandle?, request: ConnectionRequest): Connection {
        val connection = QaConnection("out:${request.address?.schemeSpecificPart}")
        connection.setAddress(request.address, TelecomManager.PRESENTATION_ALLOWED)
        connection.setDialing()
        QaCalls.add(connection)
        Log.i(TAG, "outgoing dialing ${request.address?.schemeSpecificPart}")
        // Pretend the other side picks up after 2 seconds.
        Handler(Looper.getMainLooper()).postDelayed({
            if (connection.state == Connection.STATE_DIALING) {
                connection.setActive()
                Log.i(TAG, "outgoing active ${connection.label}")
                QaCalls.refreshConferenceable()
            }
        }, 2000)
        return connection
    }

    override fun onConference(a: Connection, b: Connection) {
        val account = QaCommandReceiver.handle(this)
        val conference = object : Conference(account) {
            override fun onDisconnect() {
                Log.i(TAG, "hung up conference")
                connections.toList().forEach { it.onDisconnect() }
                if (state != Connection.STATE_DISCONNECTED) {
                    setDisconnected(DisconnectCause(DisconnectCause.LOCAL))
                    destroy()
                }
            }
            override fun onHold() { setOnHold(); connections.forEach { it.setOnHold() }; Log.i(TAG, "held conference") }
            override fun onUnhold() { setActive(); connections.forEach { it.setActive() }; Log.i(TAG, "resumed conference") }
            override fun onSeparate(connection: Connection) = removeConnection(connection)
        }
        conference.connectionCapabilities = Connection.CAPABILITY_HOLD or Connection.CAPABILITY_SUPPORT_HOLD or
            Connection.CAPABILITY_MUTE
        conference.addConnection(a)
        conference.addConnection(b)
        a.setActive()
        b.setActive()
        conference.setActive()
        addConference(conference)
        Log.i(TAG, "merged ${(a as QaConnection).label} + ${(b as QaConnection).label}")
    }

    companion object {
        const val TAG = "QA"
    }
}

// One fake call; every action the app sends is written to the log so tests can check it.
class QaConnection(val label: String) : Connection() {
    init {
        connectionCapabilities = CAPABILITY_HOLD or CAPABILITY_SUPPORT_HOLD or CAPABILITY_MUTE
        audioModeIsVoip = false
    }

    override fun onAnswer() {
        setActive()
        Log.i(QaConnectionService.TAG, "answered $label")
        QaCalls.refreshConferenceable()
    }

    override fun onReject() = end(DisconnectCause.REJECTED, "rejected")
    override fun onDisconnect() = end(DisconnectCause.LOCAL, "hung up")
    override fun onAbort() = end(DisconnectCause.CANCELED, "aborted")

    override fun onHold() {
        setOnHold()
        Log.i(QaConnectionService.TAG, "held $label")
    }

    override fun onUnhold() {
        setActive()
        Log.i(QaConnectionService.TAG, "resumed $label")
    }

    override fun onPlayDtmfTone(c: Char) = Log.i(QaConnectionService.TAG, "dtmf $c on $label").let { }

    @Deprecated("Deprecated in Java")
    override fun onCallAudioStateChanged(state: CallAudioState) {
        Log.i(QaConnectionService.TAG, "audio muted=${state.isMuted} route=${CallAudioState.audioRouteToString(state.route)}")
    }

    override fun onSilence() = Log.i(QaConnectionService.TAG, "ringer silenced $label").let { }

    fun end(code: Int, what: String) {
        val conf = conference
        setDisconnected(DisconnectCause(code))
        conf?.removeConnection(this)
        destroy()
        QaCalls.remove(this)
        Log.i(QaConnectionService.TAG, "$what $label")
        // Like a real conference: with fewer than two people left it closes (the last person stays as a normal call).
        if (conf != null && conf.state != STATE_DISCONNECTED && conf.connections.size < 2) {
            conf.connections.toList().forEach { conf.removeConnection(it) }
            conf.setDisconnected(DisconnectCause(code))
            conf.destroy()
        }
        QaCalls.refreshConferenceable()
    }
}

// The fake calls that are currently alive.
object QaCalls {
    private val calls = mutableListOf<QaConnection>()

    fun add(c: QaConnection) = synchronized(calls) { calls.add(c) }
    fun remove(c: QaConnection) = synchronized(calls) { calls.remove(c) }
    fun all(): List<QaConnection> = synchronized(calls) { calls.toList() }

    // Lets the app merge any two live calls.
    fun refreshConferenceable() {
        val live = all().filter { it.state == Connection.STATE_ACTIVE || it.state == Connection.STATE_HOLDING }
        live.forEach { c -> c.setConferenceableConnections(live.filter { it !== c }) }
    }

    // The other side hangs up: a ringing call becomes missed, a live call ends normally.
    fun remoteHangup() = all().forEach {
        if (it.state == Connection.STATE_RINGING) it.end(DisconnectCause.MISSED, "missed (caller gave up)")
        else it.end(DisconnectCause.REMOTE, "remote hung up")
    }
}
