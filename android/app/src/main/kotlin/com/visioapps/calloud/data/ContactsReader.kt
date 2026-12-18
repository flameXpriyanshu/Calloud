package com.visioapps.calloud.data

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.ContactsContract
import android.util.Log
import androidx.core.content.ContextCompat

// Reads saved contacts and finds the contact name for a phone number.
object ContactsReader {

    private const val TAG = "ContactsReader"

    private fun canRead(ctx: Context): Boolean =
        ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED

    // Returns the saved contact name for a number, or null if the number is not saved.
    fun findName(ctx: Context, number: String?): String? {
        if (number.isNullOrBlank() || !canRead(ctx)) return null
        return try {
            val uri = Uri.withAppendedPath(ContactsContract.PhoneLookup.CONTENT_FILTER_URI, Uri.encode(number))
            ctx.contentResolver.query(uri, arrayOf(ContactsContract.PhoneLookup.DISPLAY_NAME), null, null, null)
                ?.use { if (it.moveToFirst()) it.getString(0) else null }
        } catch (e: Exception) {
            Log.w(TAG, "Name lookup failed", e)
            null
        }
    }

    // Returns the saved contact's id for a number, or null if the number is not saved.
    fun findContactId(ctx: Context, number: String?): Long? {
        if (number.isNullOrBlank() || !canRead(ctx)) return null
        return try {
            val uri = Uri.withAppendedPath(ContactsContract.PhoneLookup.CONTENT_FILTER_URI, Uri.encode(number))
            ctx.contentResolver.query(uri, arrayOf(ContactsContract.PhoneLookup._ID), null, null, null)
                ?.use { if (it.moveToFirst()) it.getLong(0) else null }
        } catch (e: Exception) {
            Log.w(TAG, "Contact lookup failed", e)
            null
        }
    }

    // Every contact phone number, sorted by name, as maps for Flutter.
    fun readAll(ctx: Context): List<Map<String, Any?>> {
        if (!canRead(ctx)) throw SecurityException("Contacts permission is missing")
        val result = ArrayList<Map<String, Any?>>()
        val seen = HashSet<String>()
        ctx.contentResolver.query(
            ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
            arrayOf(
                ContactsContract.CommonDataKinds.Phone.CONTACT_ID,
                ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME_PRIMARY,
                ContactsContract.CommonDataKinds.Phone.NUMBER,
                ContactsContract.CommonDataKinds.Phone.TYPE,
                ContactsContract.CommonDataKinds.Phone.LABEL,
                ContactsContract.CommonDataKinds.Phone.STARRED,
            ),
            null,
            null,
            "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME_PRIMARY} COLLATE NOCASE ASC",
        )?.use { c ->
            while (c.moveToNext()) {
                val contactId = c.getLong(0)
                val number = c.getString(2) ?: continue
                val digits = number.filter { it.isDigit() || it == '+' }
                if (!seen.add("$contactId:$digits")) continue
                val label = ContactsContract.CommonDataKinds.Phone.getTypeLabel(
                    ctx.resources,
                    c.getInt(3),
                    c.getString(4),
                ).toString()
                result.add(
                    mapOf(
                        "contactId" to contactId.toString(),
                        "name" to (c.getString(1) ?: number),
                        "number" to number,
                        "label" to label,
                        "starred" to (c.getInt(5) == 1),
                    ),
                )
            }
        }
        return result
    }
}
