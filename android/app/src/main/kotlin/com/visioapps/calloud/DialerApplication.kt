package com.visioapps.calloud

import android.app.Application
import com.visioapps.calloud.missed.ScreenEventsReceiver
import com.visioapps.calloud.util.NotificationHelper

// Runs once when the app process starts: prepares notification channels and the unlock listener.
class DialerApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        NotificationHelper.createChannels(this)
        ScreenEventsReceiver.register(this)
    }
}
