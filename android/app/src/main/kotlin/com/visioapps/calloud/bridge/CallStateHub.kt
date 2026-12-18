package com.visioapps.calloud.bridge

import android.os.Handler
import android.os.Looper
import com.visioapps.calloud.MainActivity
import com.visioapps.calloud.telecom.CallManager
import com.visioapps.calloud.whatsapp.WhatsAppCallManager
import io.flutter.plugin.common.EventChannel

// Sends a fresh picture of all calls (phone + WhatsApp) to Flutter whenever anything changes.
object CallStateHub {

    private val mainHandler = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null

    // Connects Flutter's listener and immediately sends it the current state.
    val streamHandler = object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
            sink = events
            events.success(snapshot())
        }

        override fun onCancel(arguments: Any?) {
            sink = null
        }
    }

    // Forgets the Flutter listener (used when the screen is destroyed).
    fun detach() {
        sink = null
    }

    // Pushes the latest call state to Flutter and updates lock-screen behaviour.
    fun publish() {
        mainHandler.post {
            sink?.success(snapshot())
            MainActivity.current?.applyCallWindowFlags()
        }
    }

    // Builds the full call state as plain maps/lists that Flutter can read.
    fun snapshot(): Map<String, Any?> = mapOf(
        "calls" to CallManager.callMaps(),
        "audio" to CallManager.audioMap(),
        "whatsapp" to WhatsAppCallManager.ringingMap(),
    )
}
