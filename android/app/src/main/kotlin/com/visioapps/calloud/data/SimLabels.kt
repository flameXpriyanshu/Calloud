package com.visioapps.calloud.data

import android.content.Context
import android.os.Build
import android.telecom.TelecomManager
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import android.util.Log

// Works out which SIM a call used: its slot ("SIM 1") and the carrier name.
object SimLabels {
    private const val TAG = "SimLabels"

    data class Sim(val slot: Int, val name: String?)

    // The phone's SIMs keyed by the account id Android writes into the call history; empty if Android will not say.
    fun read(ctx: Context): Map<String, Sim> {
        val telecom = ctx.getSystemService(TelecomManager::class.java) ?: return emptyMap()
        val handles = try {
            telecom.callCapablePhoneAccounts
        } catch (e: SecurityException) {
            Log.w(TAG, "No permission to read SIM accounts", e)
            return emptyMap()
        }
        val telephony = ctx.getSystemService(TelephonyManager::class.java)
        val subscriptions = ctx.getSystemService(SubscriptionManager::class.java)
        val result = HashMap<String, Sim>()
        handles.forEachIndexed { index, handle ->
            var slot = index + 1
            var name = try {
                telecom.getPhoneAccount(handle)?.label?.toString()
            } catch (e: SecurityException) {
                null
            }
            var subscriptionId: Int? = null
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && telephony != null && subscriptions != null) {
                try {
                    val id = telephony.getSubscriptionId(handle)
                    val info = subscriptions.getActiveSubscriptionInfo(id)
                    if (info != null) {
                        subscriptionId = id
                        slot = info.simSlotIndex + 1
                        name = info.carrierName?.toString()?.takeIf { it.isNotBlank() } ?: name
                    }
                } catch (e: Exception) {
                    Log.w(TAG, "Could not read SIM slot", e)
                }
            }
            val sim = Sim(slot, name?.trim()?.takeIf { it.isNotEmpty() })
            result[handle.id] = sim
            // Some phones store the subscription number instead of the account id.
            subscriptionId?.let { result.putIfAbsent(it.toString(), sim) }
        }
        return result
    }
}
