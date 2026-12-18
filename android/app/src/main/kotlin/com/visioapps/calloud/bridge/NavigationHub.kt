package com.visioapps.calloud.bridge

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

// Tells Flutter which screen to open (for example the missed-call summary), even if Flutter starts later.
object NavigationHub {

    private const val MAX_PENDING = 5
    private val mainHandler = Handler(Looper.getMainLooper())
    private val pending = ArrayDeque<Map<String, Any?>>()
    private var sink: EventChannel.EventSink? = null

    // Connects Flutter's listener and delivers anything that was waiting.
    val streamHandler = object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
            sink = events
            while (pending.isNotEmpty()) events.success(pending.removeFirst())
        }

        override fun onCancel(arguments: Any?) {
            sink = null
        }
    }

    // Forgets the Flutter listener (used when the screen is destroyed).
    fun detach() {
        sink = null
    }

    // Sends a navigation request now, or keeps it until Flutter is ready.
    fun post(event: Map<String, Any?>) {
        mainHandler.post {
            val target = sink
            if (target != null) {
                target.success(event)
            } else {
                pending.addLast(event)
                while (pending.size > MAX_PENDING) pending.removeFirst()
            }
        }
    }
}
