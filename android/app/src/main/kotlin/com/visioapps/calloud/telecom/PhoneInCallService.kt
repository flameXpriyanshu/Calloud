package com.visioapps.calloud.telecom

import android.content.Intent
import android.telecom.Call
import android.telecom.CallAudioState
import android.telecom.InCallService
import com.visioapps.calloud.bridge.LaunchRoutes
import com.visioapps.calloud.util.Launcher

// Android connects to this service for every call once the app is the default phone app.
class PhoneInCallService : InCallService() {

    override fun onCreate() {
        super.onCreate()
        CallManager.attachService(this)
    }

    override fun onDestroy() {
        CallManager.detachService(this)
        super.onDestroy()
    }

    override fun onCallAdded(call: Call) {
        super.onCallAdded(call)
        CallManager.onCallAdded(this, call)
    }

    override fun onCallRemoved(call: Call) {
        super.onCallRemoved(call)
        CallManager.onCallRemoved(this, call)
    }

    // Android disconnects this service once no calls are left; clear any call it did not report as removed.
    override fun onUnbind(intent: Intent?): Boolean {
        CallManager.onServiceUnbound(this)
        return super.onUnbind(intent)
    }

    @Deprecated("Deprecated in Java")
    override fun onCallAudioStateChanged(audioState: CallAudioState?) {
        CallManager.onAudioStateChanged(this, audioState)
    }

    // Android calls this when a volume key (or power key) is pressed while the phone rings.
    override fun onSilenceRinger() {
        super.onSilenceRinger()
        HardwareKeyAnswer.onSilenceRingerRequested(this)
    }

    // Android asks the app to show its call screen again (e.g. user tapped the green status-bar chip).
    override fun onBringToForeground(showDialpad: Boolean) {
        super.onBringToForeground(showDialpad)
        Launcher.showCallUi(this, LaunchRoutes.ONGOING_CALL)
    }
}
