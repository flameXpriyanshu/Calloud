package com.visioapps.calloud.telecom

import android.content.Context
import android.os.PowerManager

// Turns the screen off when the phone is held against the ear during a call.
object ProximityHelper {

    private const val MAX_HOLD_MS = 4 * 60 * 60 * 1000L
    private var wakeLock: PowerManager.WakeLock? = null

    // Switches the "screen off near ear" behaviour on or off.
    fun update(ctx: Context, enable: Boolean) {
        val power = ctx.getSystemService(PowerManager::class.java) ?: return
        if (!power.isWakeLockLevelSupported(PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK)) return
        if (enable) {
            val lock = wakeLock ?: power.newWakeLock(
                PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK,
                "calloud:proximity",
            ).also { wakeLock = it }
            if (!lock.isHeld) lock.acquire(MAX_HOLD_MS)
        } else {
            wakeLock?.takeIf { it.isHeld }?.release(PowerManager.RELEASE_FLAG_WAIT_FOR_NO_PROXIMITY)
        }
    }
}
