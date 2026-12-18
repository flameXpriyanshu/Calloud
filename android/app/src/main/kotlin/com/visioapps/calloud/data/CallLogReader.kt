package com.visioapps.calloud.data

import android.content.Context
import android.provider.CallLog

// Reads the phone's call history.
object CallLogReader {

    // The newest call history entries (up to [limit]) as maps for Flutter.
    fun read(ctx: Context, limit: Int): List<Map<String, Any?>> {
        val result = ArrayList<Map<String, Any?>>()
        val nameCache = HashMap<String, String?>()
        val sims = SimLabels.read(ctx)
        ctx.contentResolver.query(
            CallLog.Calls.CONTENT_URI,
            arrayOf(
                CallLog.Calls._ID,
                CallLog.Calls.NUMBER,
                CallLog.Calls.CACHED_NAME,
                CallLog.Calls.TYPE,
                CallLog.Calls.DATE,
                CallLog.Calls.DURATION,
                CallLog.Calls.NUMBER_PRESENTATION,
                CallLog.Calls.PHONE_ACCOUNT_ID,
            ),
            null,
            null,
            "${CallLog.Calls.DATE} DESC",
        )?.use { c ->
            while (c.moveToNext() && result.size < limit) {
                val number = c.getString(1).orEmpty()
                val presentation = c.getInt(6)
                // Look up names that Android did not store (e.g. contact saved after the call).
                val name = c.getString(2)?.takeIf { it.isNotBlank() }
                    ?: if (number.isBlank()) null else nameCache.getOrPut(number) { ContactsReader.findName(ctx, number) }
                val sim = c.getString(7)?.let { sims[it] }
                result.add(
                    mapOf(
                        "id" to c.getLong(0).toString(),
                        "number" to number,
                        "name" to name,
                        "type" to c.getInt(3),
                        "date" to c.getLong(4),
                        "duration" to c.getLong(5),
                        "isPrivate" to (number.isBlank() || presentation != CallLog.Calls.PRESENTATION_ALLOWED),
                        "simSlot" to sim?.slot,
                        "simName" to sim?.name,
                    ),
                )
            }
        }
        return result
    }
}
