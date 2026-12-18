package com.visioapps.calloud.missed

import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.SystemClock
import androidx.core.content.ContextCompat

// Listens for the screen turning on/off and the phone being unlocked.
object ScreenEventsReceiver : BroadcastReceiver() {

    @Volatile
    private var lastScreenChangeAt = 0L
    private var registered = false

    // Starts listening (done once when the app process starts).
    fun register(ctx: Context) {
        if (registered) return
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_USER_PRESENT)
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
        }
        ContextCompat.registerReceiver(ctx.applicationContext, this, filter, ContextCompat.RECEIVER_EXPORTED)
        registered = true
    }

    // True if the screen turned on or off after the given time (used to spot power-button presses).
    fun screenChangedSince(time: Long): Boolean = lastScreenChangeAt >= time

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_SCREEN_OFF -> lastScreenChangeAt = SystemClock.elapsedRealtime()
            Intent.ACTION_SCREEN_ON -> {
                lastScreenChangeAt = SystemClock.elapsedRealtime()
                // Phones without a lock screen never send "unlocked", so treat screen-on as unlocked.
                val keyguard = context.getSystemService(KeyguardManager::class.java)
                if (keyguard?.isKeyguardLocked == false) MissedCallPresenter.onUserUnlocked(context)
            }
            Intent.ACTION_USER_PRESENT -> MissedCallPresenter.onUserUnlocked(context)
        }
    }
}
