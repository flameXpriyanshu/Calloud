package com.visioapps.calloud.whatsapp

import android.content.Context
import com.visioapps.calloud.bridge.DataChangeHub
import org.json.JSONArray
import org.json.JSONObject

// The app's own history of WhatsApp calls (Android does not share WhatsApp's call list), shown in Recents > WhatsApp.
object WhatsAppCallLogStore {

    private const val PREFS = "whatsapp_call_log"
    private const val KEY_ENTRIES = "entries"
    private const val KEY_COUNTER = "counter"
    private const val MAX_ENTRIES = 200
    const val ANSWERED = "answered"
    const val DECLINED = "declined"
    const val MISSED = "missed"
    const val OUTGOING = "outgoing"

    // Adds one WhatsApp call: an incoming one with how it ended (answered, declined or missed), or an outgoing one.
    @Synchronized
    fun add(ctx: Context, name: String?, number: String?, packageName: String, outcome: String, at: Long) {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val id = prefs.getLong(KEY_COUNTER, 0L) + 1
        val entry = JSONObject()
            .put("id", "wa_log_$id")
            .put("name", name.orEmpty())
            .put("number", number.orEmpty())
            .put("package", packageName)
            .put("outcome", outcome)
            .put("timestamp", at)
        val entries = listOf(entry) + read(ctx).take(MAX_ENTRIES - 1)
        prefs.edit()
            .putString(KEY_ENTRIES, JSONArray(entries).toString())
            .putLong(KEY_COUNTER, id)
            .apply()
        // Recents > WhatsApp shows the new call at once.
        DataChangeHub.notify(DataChangeHub.WHATSAPP_CALLS)
    }

    // All saved WhatsApp calls, newest first, as maps for Flutter.
    @Synchronized
    fun getAll(ctx: Context): List<Map<String, Any?>> = read(ctx)
        .sortedByDescending { it.optLong("timestamp") }
        .map { json ->
            mapOf(
                "id" to json.optString("id"),
                "name" to json.optString("name").ifBlank { null },
                "number" to json.optString("number").ifBlank { null },
                "package" to json.optString("package").ifBlank { null },
                "outcome" to json.optString("outcome"),
                "timestamp" to json.optLong("timestamp"),
            )
        }

    private fun read(ctx: Context): List<JSONObject> {
        val raw = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY_ENTRIES, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            (0 until array.length()).mapNotNull { array.optJSONObject(it) }
        } catch (e: Exception) {
            emptyList()
        }
    }
}
