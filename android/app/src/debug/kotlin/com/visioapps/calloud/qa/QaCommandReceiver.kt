package com.visioapps.calloud.qa

import android.annotation.SuppressLint
import android.app.Notification
import android.app.PendingIntent
import android.app.Person
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Process
import android.provider.CallLog
import android.service.notification.StatusBarNotification
import android.telecom.PhoneAccount
import android.telecom.PhoneAccountHandle
import android.telecom.TelecomManager
import android.util.Log
import android.speech.tts.TextToSpeech
import com.visioapps.calloud.data.BlockedNumbers
import com.visioapps.calloud.whatsapp.WhatsAppCallManager

// DEBUG ONLY: test commands sent from the computer with "adb shell am broadcast".
class QaCommandReceiver : BroadcastReceiver() {

    @SuppressLint("MissingPermission")
    override fun onReceive(ctx: Context, intent: Intent) {
        val telecom = ctx.getSystemService(TelecomManager::class.java)
        val number = intent.getStringExtra("number") ?: "9000000001"
        val name = intent.getStringExtra("name")
        Log.i(TAG, "command ${intent.getStringExtra("cmd")} $number ${name.orEmpty()}")
        when (intent.getStringExtra("cmd")) {
            "register" -> {
                val account = PhoneAccount.builder(handle(ctx), "QA Test Line")
                    .setCapabilities(PhoneAccount.CAPABILITY_CALL_PROVIDER)
                    .addSupportedUriScheme(PhoneAccount.SCHEME_TEL)
                    .build()
                telecom.registerPhoneAccount(account)
                Log.i(TAG, "registered ${handle(ctx).componentName.flattenToShortString()} $ACCOUNT_ID")
            }
            "unregister" -> telecom.unregisterPhoneAccount(handle(ctx))
            "incoming" -> telecom.addNewIncomingCall(handle(ctx), Bundle().apply {
                putParcelable(TelecomManager.EXTRA_INCOMING_CALL_ADDRESS, Uri.fromParts("tel", number, null))
                if (name != null) putString(EXTRA_NAME, name)
            })
            "outgoing" -> telecom.placeCall(Uri.fromParts("tel", number, null), Bundle().apply {
                putParcelable(TelecomManager.EXTRA_PHONE_ACCOUNT_HANDLE, handle(ctx))
            })
            "remote_hangup" -> QaCalls.remoteHangup()
            "state" -> QaCalls.all().forEach { Log.i(TAG, "call ${it.label} state=${it.state}") }
            "wa_incoming" -> WhatsAppCallManager.onNotificationPosted(ctx, waIncoming(ctx, name ?: "Neha Sharma"))
            "wa_ongoing" -> WhatsAppCallManager.onNotificationPosted(ctx, waOngoing(ctx, name ?: "Neha Sharma"))
            "wa_gone" -> WhatsAppCallManager.onNotificationRemoved(ctx, waIncoming(ctx, name ?: "Neha Sharma"))
            "wa_answer_pressed" -> Log.i(TAG, "WhatsApp Answer button pressed")
            "wa_decline_pressed" -> Log.i(TAG, "WhatsApp Decline button pressed")
            "block" -> Log.i(TAG, "block $number -> ${BlockedNumbers.block(ctx, number)} isBlocked=${BlockedNumbers.isBlocked(ctx, number)}")
            "unblock" -> Log.i(TAG, "unblock $number -> ${BlockedNumbers.unblock(ctx, number)} isBlocked=${BlockedNumbers.isBlocked(ctx, number)}")
            "tts_voices" -> {
                var engine: TextToSpeech? = null
                engine = TextToSpeech(ctx.applicationContext) { status ->
                    val tts = engine ?: return@TextToSpeech
                    Log.i(TAG, "tts init=$status defaultEngine=${tts.defaultEngine}")
                    tts.voices.orEmpty().filter { it.locale.toLanguageTag().equals("en-IN", true) }.forEach {
                        Log.i(TAG, "voice ${it.name} network=${it.isNetworkConnectionRequired} installed=${"notInstalled" !in it.features} quality=${it.quality}")
                    }
                    tts.shutdown()
                }
            }
            "cleanup_calllog" -> {
                val removed = ctx.contentResolver.delete(
                    CallLog.Calls.CONTENT_URI,
                    "${CallLog.Calls.PHONE_ACCOUNT_COMPONENT_NAME} = ?",
                    arrayOf(handle(ctx).componentName.flattenToString()),
                )
                Log.i(TAG, "removed $removed QA call log rows")
            }
        }
    }

    // A notification shaped like WhatsApp's incoming-call one (Android CallStyle with Answer/Decline).
    private fun waIncoming(ctx: Context, caller: String): StatusBarNotification {
        val person = Person.Builder().setName(caller).build()
        val notification = Notification.Builder(ctx, "qa")
            .setSmallIcon(android.R.drawable.sym_call_incoming)
            .setCategory(Notification.CATEGORY_CALL)
            .setContentTitle(caller)
            .setContentText("Incoming voice call")
            .setStyle(Notification.CallStyle.forIncomingCall(person, button(ctx, "wa_decline_pressed", 1), button(ctx, "wa_answer_pressed", 2)))
            .build()
        return fromWhatsApp(notification, WA_RING_ID)
    }

    private fun waOngoing(ctx: Context, caller: String): StatusBarNotification {
        val person = Person.Builder().setName(caller).build()
        val notification = Notification.Builder(ctx, "qa")
            .setSmallIcon(android.R.drawable.sym_call_outgoing)
            .setCategory(Notification.CATEGORY_CALL)
            .setContentTitle(caller)
            .setContentText("Ongoing voice call")
            .setStyle(Notification.CallStyle.forOngoingCall(person, button(ctx, "wa_hangup_pressed", 3)))
            .build()
        return fromWhatsApp(notification, WA_ONGOING_ID)
    }

    @Suppress("DEPRECATION")
    private fun fromWhatsApp(notification: Notification, id: Int) = StatusBarNotification(
        "com.whatsapp", "com.whatsapp", id, "qa", Process.myUid(), 0, 0, notification, Process.myUserHandle(), System.currentTimeMillis(),
    )

    private fun button(ctx: Context, cmd: String, code: Int): PendingIntent = PendingIntent.getBroadcast(
        ctx, code,
        Intent(ctx, QaCommandReceiver::class.java).putExtra("cmd", cmd),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    companion object {
        const val TAG = "QA"
        const val EXTRA_NAME = "qa_name"
        const val ACCOUNT_ID = "qa_line"
        private const val WA_RING_ID = 7701
        private const val WA_ONGOING_ID = 7702

        fun handle(ctx: Context) = PhoneAccountHandle(ComponentName(ctx, QaConnectionService::class.java), ACCOUNT_ID)
    }
}
