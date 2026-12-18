package com.visioapps.calloud.util

import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.ContactsContract
import android.util.Log
import com.visioapps.calloud.data.ContactsReader

// Opens other apps for a phone number: the messages app, or the contacts app to see or save the number.
object PhoneActions {

    private const val TAG = "PhoneActions"

    // Opens the default messages app with a new text message to this number.
    fun sendSms(ctx: Context, number: String): Boolean {
        if (number.isBlank()) return false
        val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:${Uri.encode(number)}"))
        return tryStart(ctx, intent)
    }

    // Opens the saved contact for this number, or the contacts app's "add / save to contact" page when unsaved.
    fun openContactCard(ctx: Context, number: String): Boolean {
        if (number.isBlank()) return false
        val contactId = ContactsReader.findContactId(ctx, number)
        if (contactId != null) {
            val view = Intent(Intent.ACTION_VIEW, ContentUris.withAppendedId(ContactsContract.Contacts.CONTENT_URI, contactId))
            if (tryStart(ctx, view)) return true
        }
        val addOrEdit = Intent(Intent.ACTION_INSERT_OR_EDIT)
            .setType(ContactsContract.Contacts.CONTENT_ITEM_TYPE)
            .putExtra(ContactsContract.Intents.Insert.PHONE, number)
        if (tryStart(ctx, addOrEdit)) return true
        val insert = Intent(ContactsContract.Intents.Insert.ACTION)
            .setType(ContactsContract.RawContacts.CONTENT_TYPE)
            .putExtra(ContactsContract.Intents.Insert.PHONE, number)
        return tryStart(ctx, insert)
    }

    private fun tryStart(ctx: Context, intent: Intent): Boolean = try {
        ctx.startActivity(intent)
        true
    } catch (e: Exception) {
        Log.w(TAG, "Could not open ${intent.action}", e)
        false
    }
}
