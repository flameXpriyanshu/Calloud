package com.visioapps.calloud.bridge

import android.content.Context
import android.database.ContentObserver
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.BlockedNumberContract
import android.provider.CallLog
import android.provider.ContactsContract
import android.util.Log
import io.flutter.plugin.common.EventChannel

// Tells Flutter the moment the phone's call history, contacts or block list change (and when the app's own
// WhatsApp call history gets a call), so every list shows the change at once, without pulling to refresh.
object DataChangeHub {

    const val CALL_LOG = "callLog"
    const val CONTACTS = "contacts"
    const val BLOCKED = "blocked"
    const val WHATSAPP_CALLS = "whatsAppCalls"

    private const val TAG = "DataChangeHub"
    private val mainHandler = Handler(Looper.getMainLooper())
    private val observers = HashMap<String, ContentObserver>()
    private var sink: EventChannel.EventSink? = null

    val streamHandler = object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
            sink = events
        }

        override fun onCancel(arguments: Any?) {
            sink = null
        }
    }

    // Forgets the Flutter listener (used when the screen is destroyed).
    fun detach() {
        sink = null
    }

    // Starts watching everything the app may read now. Called again after permissions or the default-app role
    // are granted; lists that are already watched are skipped.
    fun watch(ctx: Context) {
        val app = ctx.applicationContext
        watchUri(app, CALL_LOG, CallLog.CONTENT_URI)
        watchUri(app, CONTACTS, ContactsContract.AUTHORITY_URI)
        watchUri(app, BLOCKED, BlockedNumberContract.AUTHORITY_URI)
    }

    // Sends one change to Flutter. When Flutter is not listening it is dropped: Flutter reloads every list
    // when the app opens or comes back to the front.
    fun notify(kind: String) {
        mainHandler.post { sink?.success(mapOf("kind" to kind)) }
    }

    private fun watchUri(ctx: Context, kind: String, uri: Uri) {
        if (observers.containsKey(kind)) return
        val observer = object : ContentObserver(mainHandler) {
            override fun onChange(selfChange: Boolean) = notify(kind)
        }
        try {
            ctx.contentResolver.registerContentObserver(uri, true, observer)
            observers[kind] = observer
        } catch (e: SecurityException) {
            // Not allowed yet (permission missing); watch() is called again once it is granted.
            Log.i(TAG, "Cannot watch $kind yet")
        }
    }
}
