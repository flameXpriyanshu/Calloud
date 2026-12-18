package com.visioapps.calloud.bridge

import android.app.KeyguardManager
import com.visioapps.calloud.MainActivity
import com.visioapps.calloud.telecom.CallManager
import com.visioapps.calloud.whatsapp.WhatsAppCallManager
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

// Receives call actions from Flutter (answer, hang up, mute, speaker, hold...) and runs them.
class CallsMethodHandler(private val activity: MainActivity) : MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<String>("id").orEmpty()
        when (call.method) {
            "getSnapshot" -> result.success(CallStateHub.snapshot())
            "placeCall" -> placeCall(call.argument<String>("number").orEmpty(), result)
            "answer" -> result.success(CallManager.answer(id))
            "reject" -> result.success(CallManager.reject(id))
            "rejectWithMessage" -> result.success(
                CallManager.rejectWithMessage(id, call.argument<String>("message").orEmpty()),
            )
            "silenceRinging" -> result.success(CallManager.silenceRinging(activity))
            "hideIncomingCall" -> {
                // Opened by the call over another app (e.g. a game) or the lock screen: go back there.
                // Otherwise (the user was in this app) just hide the call screen inside the app.
                val locked = activity.getSystemService(KeyguardManager::class.java)?.isKeyguardLocked == true
                val leaveApp = activity.openedForCall || locked
                CallManager.onIncomingScreenHidden(activity, showBanner = leaveApp)
                WhatsAppCallManager.onIncomingScreenHidden()
                if (leaveApp) activity.moveTaskToBack(true)
                result.success(leaveApp)
            }
            "hangup" -> result.success(CallManager.hangup(id))
            "endOthersAndAnswer" -> result.success(CallManager.endOthersAndAnswer(id))
            "setHold" -> result.success(CallManager.setHold(id, call.argument<Boolean>("hold") ?: false))
            "setMuted" -> result.success(CallManager.setMuted(call.argument<Boolean>("muted") ?: false))
            "setAudioRoute" -> result.success(CallManager.setAudioRoute(call.argument<String>("route").orEmpty()))
            "playDtmf" -> {
                val digit = call.argument<String>("digit")?.firstOrNull()
                result.success(digit != null && CallManager.playDtmf(digit))
            }
            "startDtmf" -> {
                val digit = call.argument<String>("digit")?.firstOrNull()
                result.success(digit != null && CallManager.startDtmf(digit))
            }
            "stopDtmf" -> result.success(CallManager.stopDtmf())
            "merge" -> result.success(CallManager.merge())
            "swap" -> result.success(CallManager.swap())
            "selectAccount" -> result.success(
                CallManager.selectPhoneAccount(id, call.argument<String>("accountId").orEmpty()),
            )
            "answerWhatsApp" -> {
                val answered = WhatsAppCallManager.answer(activity)
                // Step aside so WhatsApp's own call screen is visible.
                if (answered) activity.moveTaskToBack(true)
                result.success(answered)
            }
            "declineWhatsApp" -> result.success(WhatsAppCallManager.decline(activity))
            else -> result.notImplemented()
        }
    }

    private fun placeCall(number: String, result: MethodChannel.Result) {
        if (number.isBlank()) {
            result.error("INVALID_NUMBER", "Number is empty", null)
            return
        }
        try {
            CallManager.placeCall(activity, number)
            result.success(true)
        } catch (e: SecurityException) {
            result.error("PERMISSION_DENIED", e.message, null)
        } catch (e: Exception) {
            result.error("FAILED", e.message, null)
        }
    }
}
