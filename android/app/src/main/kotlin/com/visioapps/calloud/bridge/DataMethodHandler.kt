package com.visioapps.calloud.bridge

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.visioapps.calloud.MainActivity
import com.visioapps.calloud.data.BlockedNumbers
import com.visioapps.calloud.data.CallLogReader
import com.visioapps.calloud.data.ContactsReader
import com.visioapps.calloud.missed.MissedCallStore
import com.visioapps.calloud.whatsapp.WhatsAppCallLogStore
import com.visioapps.calloud.whatsapp.WhatsAppChatOpener
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

// Gives Flutter the phone's data: call history, contacts, blocked numbers and missed calls.
class DataMethodHandler(private val context: Context) : MethodChannel.MethodCallHandler {

    // Database reads run on a background thread so the screen never freezes.
    private val worker = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val number = call.argument<String>("number").orEmpty()
        when (call.method) {
            "getCallLog" -> inBackground(result) { CallLogReader.read(context, call.argument<Int>("limit") ?: 300) }
            "watchChanges" -> {
                DataChangeHub.watch(context)
                result.success(true)
            }
            "getContacts" -> inBackground(result) { ContactsReader.readAll(context) }
            "getBlockedNumbers" -> inBackground(result) { BlockedNumbers.list(context) }
            "blockNumber" -> inBackground(result) { BlockedNumbers.block(context, number) }
            "unblockNumber" -> inBackground(result) { BlockedNumbers.unblock(context, number) }
            "getMissedCalls" -> inBackground(result) { MissedCallStore.getAll(context) }
            "getWhatsAppCallLog" -> inBackground(result) { WhatsAppCallLogStore.getAll(context) }
            "markMissedCallsSeen" -> inBackground(result) {
                MissedCallStore.markSeen(context, call.argument<List<String>>("ids").orEmpty())
                true
            }
            "clearMissedCalls" -> inBackground(result) {
                MissedCallStore.clearAndMarkRead(context)
                true
            }
            "openWhatsAppChat" -> inBackground(result) {
                WhatsAppChatOpener.open(
                    MainActivity.current ?: context,
                    call.argument<String>("name"),
                    call.argument<String>("number"),
                    call.argument<String>("package"),
                )
            }
            else -> result.notImplemented()
        }
    }

    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) {
        worker.execute {
            try {
                val value = work()
                mainHandler.post { result.success(value) }
            } catch (e: SecurityException) {
                mainHandler.post { result.error("PERMISSION_DENIED", e.message, null) }
            } catch (e: Exception) {
                mainHandler.post { result.error("FAILED", e.message, null) }
            }
        }
    }
}
