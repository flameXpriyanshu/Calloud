package com.visioapps.calloud.util

import android.content.Context
import android.telephony.PhoneNumberUtils
import android.telephony.TelephonyManager
import java.util.Locale

// Small helpers for cleaning up phone numbers.
object PhoneNumbers {

    private val numberLike = Regex("^[+\\d][\\d\\s\\-().]{5,}$")

    // True when a text (like a WhatsApp caller title) is really a phone number.
    fun looksLikePhoneNumber(text: String): Boolean {
        val trimmed = text.trim()
        return numberLike.matches(trimmed) && trimmed.count { it.isDigit() } >= 6
    }

    // The phone's country code such as "IN", used to complete numbers without a country prefix.
    fun countryIso(ctx: Context): String {
        val telephony = ctx.getSystemService(TelephonyManager::class.java)
        val iso = telephony?.simCountryIso?.takeIf { it.isNotBlank() }
            ?: telephony?.networkCountryIso?.takeIf { it.isNotBlank() }
            ?: Locale.getDefault().country
        return iso.uppercase(Locale.ROOT)
    }

    // Turns "098765 43210" into "919876543210" (international digits, no plus), or null if unsure.
    fun toInternationalDigits(ctx: Context, number: String): String? {
        val cleaned = number.filter { it.isDigit() || it == '+' }
        if (cleaned.count { it.isDigit() } < 6) return null
        PhoneNumberUtils.formatNumberToE164(cleaned, countryIso(ctx))?.let { return it.drop(1) }
        return when {
            cleaned.startsWith("+") -> cleaned.drop(1)
            cleaned.startsWith("00") -> cleaned.drop(2)
            else -> null
        }
    }
}
