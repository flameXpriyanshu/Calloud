package com.visioapps.calloud.data

import android.content.ContentValues
import android.content.Context
import android.provider.BlockedNumberContract
import android.util.Log

// Blocks and unblocks numbers using Android's own system-wide block list.
object BlockedNumbers {

    private const val TAG = "BlockedNumbers"

    // True if the number is on the block list (false if we are not allowed to check).
    fun isBlocked(ctx: Context, number: String): Boolean = try {
        BlockedNumberContract.isBlocked(ctx, number)
    } catch (e: Exception) {
        Log.w(TAG, "Could not check block list", e)
        false
    }

    // Every blocked number with its contact name, as maps for Flutter.
    fun list(ctx: Context): List<Map<String, Any?>> {
        ensureAllowed(ctx)
        val result = ArrayList<Map<String, Any?>>()
        ctx.contentResolver.query(
            BlockedNumberContract.BlockedNumbers.CONTENT_URI,
            arrayOf(
                BlockedNumberContract.BlockedNumbers.COLUMN_ID,
                BlockedNumberContract.BlockedNumbers.COLUMN_ORIGINAL_NUMBER,
                BlockedNumberContract.BlockedNumbers.COLUMN_E164_NUMBER,
            ),
            null,
            null,
            "${BlockedNumberContract.BlockedNumbers.COLUMN_ID} DESC",
        )?.use { c ->
            while (c.moveToNext()) {
                val number = c.getString(1).orEmpty()
                result.add(
                    mapOf(
                        "id" to c.getLong(0).toString(),
                        "number" to number,
                        "e164" to c.getString(2),
                        "name" to ContactsReader.findName(ctx, number),
                    ),
                )
            }
        }
        return result
    }

    // Adds a number to the block list.
    fun block(ctx: Context, number: String): Boolean {
        ensureAllowed(ctx)
        if (isBlocked(ctx, number)) return true
        val values = ContentValues().apply {
            put(BlockedNumberContract.BlockedNumbers.COLUMN_ORIGINAL_NUMBER, number)
        }
        return ctx.contentResolver.insert(BlockedNumberContract.BlockedNumbers.CONTENT_URI, values) != null
    }

    // Removes a number from the block list.
    fun unblock(ctx: Context, number: String): Boolean {
        ensureAllowed(ctx)
        val removed = BlockedNumberContract.unblock(ctx, number)
        if (removed > 0) return true
        // Fall back to deleting the exact stored text.
        val deleted = ctx.contentResolver.delete(
            BlockedNumberContract.BlockedNumbers.CONTENT_URI,
            "${BlockedNumberContract.BlockedNumbers.COLUMN_ORIGINAL_NUMBER} = ?",
            arrayOf(number),
        )
        return deleted > 0
    }

    // Only the default phone app may use the block list.
    private fun ensureAllowed(ctx: Context) {
        if (!BlockedNumberContract.canCurrentUserBlockNumbers(ctx)) {
            throw SecurityException("Blocking is not available for this user")
        }
    }
}
