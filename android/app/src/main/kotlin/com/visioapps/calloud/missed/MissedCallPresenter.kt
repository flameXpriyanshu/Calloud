package com.visioapps.calloud.missed

import android.app.KeyguardManager
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import com.visioapps.calloud.telecom.CallManager
import com.visioapps.calloud.util.Launcher
import com.visioapps.calloud.whatsapp.WhatsAppCallManager

// Decides when to show the full-screen missed-call summary.
object MissedCallPresenter {

    private const val UNLOCK_SETTLE_MS = 400L
    private const val MIN_GAP_MS = 2000L
    private val mainHandler = Handler(Looper.getMainLooper())
    private var lastShownAt = 0L

    // The user just unlocked the phone: show the summary if anything was missed.
    fun onUserUnlocked(ctx: Context) {
        val app = ctx.applicationContext
        mainHandler.postDelayed({ maybeShow(app) }, UNLOCK_SETTLE_MS)
    }

    // A call was just missed: show the summary now if the phone is already unlocked, otherwise wait.
    fun onMissedCallRecorded(ctx: Context) {
        val keyguard = ctx.getSystemService(KeyguardManager::class.java)
        val power = ctx.getSystemService(PowerManager::class.java)
        if (keyguard?.isKeyguardLocked == false && power?.isInteractive == true) {
            maybeShow(ctx.applicationContext)
        }
    }

    // Shows the summary only for calls the user has not seen yet (closing it without OK keeps them, quietly).
    private fun maybeShow(ctx: Context) {
        if (!MissedCallStore.hasUnseen(ctx)) return
        // Never on top of a call (phone or WhatsApp); it shows when that call ends.
        if (CallManager.hasCalls() || WhatsAppCallManager.isRinging() || WhatsAppCallManager.isInCall()) return
        if (CallManager.hasActiveSelfManagedCall()) return
        val now = SystemClock.elapsedRealtime()
        if (now - lastShownAt < MIN_GAP_MS) return
        lastShownAt = now
        Launcher.showMissedSummary(ctx, MissedCallStore.count(ctx))
    }
}
