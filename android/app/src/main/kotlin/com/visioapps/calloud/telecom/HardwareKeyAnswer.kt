package com.visioapps.calloud.telecom

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import com.visioapps.calloud.missed.ScreenEventsReceiver
import com.visioapps.calloud.whatsapp.WhatsAppCallManager

// Answers a ringing call when the user presses the Volume Up key.
object HardwareKeyAnswer {

    // Wait this long to see whether the key press was actually the power button.
    private const val POWER_KEY_CHECK_MS = 600L

    // With a WhatsApp call ringing too, wait longer: answering WhatsApp also silences the ringer.
    private const val WHATSAPP_CHECK_MS = 1500L

    private val mainHandler = Handler(Looper.getMainLooper())

    // Until this time, "silence" requests are our own Silence button echoed back by Android, not a key press.
    @Volatile
    private var ignoreUntil = 0L

    // Called just before the app itself silences the ringer, so that request is not taken as Answer.
    fun ignoreSilenceRequestsFor(ms: Long) {
        ignoreUntil = SystemClock.elapsedRealtime() + ms
    }

    // True when a phone call or a WhatsApp call is ringing.
    fun isSomethingRinging(): Boolean =
        CallManager.ringingCallId() != null || WhatsAppCallManager.isRinging()

    // Answers whichever call is ringing (phone call first, then WhatsApp).
    fun answerIfRinging(ctx: Context): Boolean {
        CallManager.ringingCallId()?.let { return CallManager.answer(it) }
        if (WhatsAppCallManager.isRinging()) return WhatsAppCallManager.answer(ctx)
        return false
    }

    // While a call rings Android turns volume-key presses into a "silence ringer" request, so we answer here.
    fun onSilenceRingerRequested(ctx: Context) {
        if (SystemClock.elapsedRealtime() < ignoreUntil) return
        val power = ctx.getSystemService(PowerManager::class.java)
        val wasInteractive = power.isInteractive
        val requestedAt = SystemClock.elapsedRealtime()
        val whatsAppWasRinging = WhatsAppCallManager.isRinging()
        val appCallWasActive = CallManager.hasActiveSelfManagedCall()
        mainHandler.postDelayed({
            // A power-button press also silences the ringer, but it turns the screen on/off; ignore those.
            val screenToggled = power.isInteractive != wasInteractive ||
                ScreenEventsReceiver.screenChangedSince(requestedAt - 300)
            // The user answered the WhatsApp call itself (that silences the ringer too): leave the phone call alone.
            val whatsAppAnswered = (whatsAppWasRinging && !WhatsAppCallManager.isRinging()) ||
                (!appCallWasActive && CallManager.hasActiveSelfManagedCall())
            if (!screenToggled && !whatsAppAnswered) answerIfRinging(ctx)
        }, if (whatsAppWasRinging) WHATSAPP_CHECK_MS else POWER_KEY_CHECK_MS)
    }
}
