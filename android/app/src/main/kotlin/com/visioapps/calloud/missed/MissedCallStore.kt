package com.visioapps.calloud.missed

import android.content.ContentValues
import android.content.Context
import android.provider.CallLog
import android.telecom.TelecomManager
import android.util.Log
import com.visioapps.calloud.util.NotificationHelper
import org.json.JSONArray
import org.json.JSONObject
import kotlin.math.abs

// Saves missed phone and WhatsApp calls on the phone until the user taps OK on the summary.
object MissedCallStore {

    private const val TAG = "MissedCallStore"
    private const val PREFS = "missed_call_store"
    private const val KEY_ENTRIES = "entries"
    private const val KEY_LAST_CLEARED = "last_cleared_at"
    private const val KEY_COUNTER = "counter"
    // Highest entry number the user has already seen in the summary (so it does not pop up again for them).
    private const val KEY_SEEN_UP_TO = "seen_up_to"
    private const val DUPLICATE_WINDOW_MS = 90_000L
    const val TYPE_PHONE = "phone"
    const val TYPE_WHATSAPP = "whatsapp"

    // Adds one missed phone call.
    @Synchronized
    fun addPhoneCall(ctx: Context, name: String?, number: String?) {
        add(ctx, TYPE_PHONE, name, number, null, System.currentTimeMillis())
    }

    // Adds one missed WhatsApp call unless the same call was already saved; returns true if added.
    @Synchronized
    fun addWhatsAppCall(ctx: Context, name: String?, number: String?, packageName: String, at: Long): Boolean {
        if (at <= prefs(ctx).getLong(KEY_LAST_CLEARED, 0L)) return false
        val duplicate = read(ctx).any {
            it.optString("type") == TYPE_WHATSAPP &&
                it.optString("name", "") == name.orEmpty() &&
                it.optString("number", "") == number.orEmpty() &&
                abs(it.optLong("timestamp") - at) < DUPLICATE_WINDOW_MS
        }
        if (duplicate) return false
        add(ctx, TYPE_WHATSAPP, name, number, packageName, at)
        return true
    }

    // All saved missed calls, newest first, as maps for Flutter.
    @Synchronized
    fun getAll(ctx: Context): List<Map<String, Any?>> = read(ctx)
        .sortedByDescending { it.optLong("timestamp") }
        .map { json ->
            mapOf(
                "id" to json.optString("id"),
                "type" to json.optString("type"),
                "name" to json.optString("name").ifBlank { null },
                "number" to json.optString("number").ifBlank { null },
                "package" to json.optString("package").ifBlank { null },
                "timestamp" to json.optLong("timestamp"),
            )
        }

    @Synchronized
    fun count(ctx: Context): Int = read(ctx).size

    // True when a missed call is waiting that the user has not seen in the summary yet.
    @Synchronized
    fun hasUnseen(ctx: Context): Boolean {
        val seenUpTo = prefs(ctx).getLong(KEY_SEEN_UP_TO, 0L)
        return read(ctx).any { entryNumber(it.optString("id")) > seenUpTo }
    }

    // Remembers that the summary showed these calls, so unlocking the phone does not open it again for them.
    @Synchronized
    fun markSeen(ctx: Context, ids: List<String>) {
        val newest = ids.maxOfOrNull { entryNumber(it) } ?: return
        val prefs = prefs(ctx)
        if (newest > prefs.getLong(KEY_SEEN_UP_TO, 0L)) prefs.edit().putLong(KEY_SEEN_UP_TO, newest).apply()
    }

    // "missed_12" -> 12 (entries are numbered in the order they were saved).
    private fun entryNumber(id: String): Long = id.substringAfterLast('_').toLongOrNull() ?: 0L

    // Empties the list, marks missed calls as seen and removes missed-call notifications.
    @Synchronized
    fun clearAndMarkRead(ctx: Context) {
        prefs(ctx).edit()
            .putString(KEY_ENTRIES, JSONArray().toString())
            .putLong(KEY_LAST_CLEARED, System.currentTimeMillis())
            .apply()
        NotificationHelper.cancel(ctx, NotificationHelper.ID_MISSED_PROMPT)
        try {
            val values = ContentValues().apply {
                put(CallLog.Calls.NEW, 0)
                put(CallLog.Calls.IS_READ, 1)
            }
            ctx.contentResolver.update(
                CallLog.Calls.CONTENT_URI,
                values,
                "${CallLog.Calls.TYPE} = ? AND ${CallLog.Calls.NEW} = 1",
                arrayOf(CallLog.Calls.MISSED_TYPE.toString()),
            )
        } catch (e: Exception) {
            Log.w(TAG, "Could not mark missed calls as read", e)
        }
        try {
            ctx.getSystemService(TelecomManager::class.java).cancelMissedCallsNotification()
        } catch (e: Exception) {
            Log.w(TAG, "Could not clear the system missed-call notification", e)
        }
    }

    private fun add(ctx: Context, type: String, name: String?, number: String?, pkg: String?, at: Long) {
        val prefs = prefs(ctx)
        val counter = prefs.getLong(KEY_COUNTER, 0L) + 1
        val entries = read(ctx).toMutableList()
        entries.add(
            JSONObject()
                .put("id", "missed_$counter")
                .put("type", type)
                .put("name", name.orEmpty())
                .put("number", number.orEmpty())
                .put("package", pkg.orEmpty())
                .put("timestamp", at),
        )
        val array = JSONArray()
        entries.forEach { array.put(it) }
        prefs.edit().putString(KEY_ENTRIES, array.toString()).putLong(KEY_COUNTER, counter).apply()
    }

    private fun read(ctx: Context): List<JSONObject> {
        val raw = prefs(ctx).getString(KEY_ENTRIES, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            (0 until array.length()).map { array.getJSONObject(it) }
        } catch (e: Exception) {
            Log.w(TAG, "Missed-call list was unreadable; starting fresh", e)
            emptyList()
        }
    }

    private fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
