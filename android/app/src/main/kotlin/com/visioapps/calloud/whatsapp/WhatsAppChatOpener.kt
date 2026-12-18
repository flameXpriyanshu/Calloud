package com.visioapps.calloud.whatsapp

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.ContactsContract
import android.util.Log
import com.visioapps.calloud.util.PhoneNumbers

// Opens the WhatsApp chat of a caller so the user can call them back from WhatsApp.
object WhatsAppChatOpener {

    private const val TAG = "WhatsAppChatOpener"
    private val profileMimeTypes = arrayOf(
        "vnd.android.cursor.item/vnd.com.whatsapp.profile",
        "vnd.android.cursor.item/vnd.com.whatsapp.w4b.profile",
    )

    // Returns "chat" (chat opened), "app" (only WhatsApp opened), "not_installed" or "failed".
    fun open(ctx: Context, name: String?, number: String?, preferredPackage: String?): String {
        val candidates = listOfNotNull(preferredPackage) + WhatsAppCallManager.PACKAGES
        val pkg = candidates.firstOrNull { isInstalled(ctx, it) } ?: return "not_installed"

        val digits = resolveDigits(ctx, name, number)
        if (digits != null) {
            val chat = Intent(Intent.ACTION_VIEW, Uri.parse("https://api.whatsapp.com/send?phone=$digits"))
                .setPackage(pkg)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            if (tryStart(ctx, chat)) return "chat"
        }
        val launch = ctx.packageManager.getLaunchIntentForPackage(pkg)?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return if (launch != null && tryStart(ctx, launch)) "app" else "failed"
    }

    // Finds the caller's full international number from the number itself or from the saved contact.
    private fun resolveDigits(ctx: Context, name: String?, number: String?): String? {
        if (!number.isNullOrBlank()) PhoneNumbers.toInternationalDigits(ctx, number)?.let { return it }
        if (name.isNullOrBlank()) return null
        whatsAppIdForName(ctx, name)?.let { return it }
        return phoneForName(ctx, name)?.let { PhoneNumbers.toInternationalDigits(ctx, it) }
    }

    // WhatsApp stores ids like "919876543210@s.whatsapp.net" in the contact; the digits are the number.
    private fun whatsAppIdForName(ctx: Context, name: String): String? = safeQuery {
        ctx.contentResolver.query(
            ContactsContract.Data.CONTENT_URI,
            arrayOf(ContactsContract.Data.DATA1),
            "${ContactsContract.Data.MIMETYPE} IN (?, ?) AND ${ContactsContract.Data.DISPLAY_NAME} = ?",
            arrayOf(profileMimeTypes[0], profileMimeTypes[1], name),
            null,
        )?.use { cursor ->
            if (cursor.moveToFirst()) cursor.getString(0)?.substringBefore('@')?.filter { it.isDigit() } else null
        }?.takeIf { it.length >= 6 }
    }

    private fun phoneForName(ctx: Context, name: String): String? = safeQuery {
        ctx.contentResolver.query(
            ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
            arrayOf(ContactsContract.CommonDataKinds.Phone.NUMBER),
            "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} = ?",
            arrayOf(name),
            null,
        )?.use { cursor -> if (cursor.moveToFirst()) cursor.getString(0) else null }
    }

    private fun isInstalled(ctx: Context, pkg: String): Boolean = try {
        ctx.packageManager.getPackageInfo(pkg, 0)
        true
    } catch (e: PackageManager.NameNotFoundException) {
        false
    }

    private fun tryStart(ctx: Context, intent: Intent): Boolean = try {
        ctx.startActivity(intent)
        true
    } catch (e: Exception) {
        Log.w(TAG, "Could not open WhatsApp", e)
        false
    }

    private fun <T> safeQuery(block: () -> T?): T? = try {
        block()
    } catch (e: Exception) {
        Log.w(TAG, "Contact lookup failed", e)
        null
    }
}
