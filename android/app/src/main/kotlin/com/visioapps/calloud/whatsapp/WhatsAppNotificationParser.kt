package com.visioapps.calloud.whatsapp

import android.app.Notification
import android.app.PendingIntent
import android.os.Bundle
import android.service.notification.StatusBarNotification
import com.visioapps.calloud.util.PhoneNumbers

// Reads a WhatsApp notification and works out if it is an incoming, ongoing or missed call.
object WhatsAppNotificationParser {

    enum class Kind { INCOMING, ONGOING, MISSED, OTHER }

    // What we learned from one WhatsApp notification.
    class Parsed(
        val kind: Kind,
        val name: String?,
        val number: String?,
        val isVideo: Boolean,
        val answerIntent: PendingIntent?,
        val declineIntent: PendingIntent?,
        val contentIntent: PendingIntent?,
        val postedAt: Long,
        // True when WhatsApp marked it as a call notification (not just text that mentions a call).
        val isCall: Boolean,
    )

    // Android's standard extra keys for call-style notifications (Android 12+).
    private const val EXTRA_CALL_TYPE = "android.callType"
    private const val EXTRA_CALL_PERSON = "android.callPerson"
    private const val EXTRA_ANSWER_INTENT = "android.answerIntent"
    private const val EXTRA_DECLINE_INTENT = "android.declineIntent"
    private const val CALL_TYPE_INCOMING = 1
    private const val CALL_TYPE_ONGOING = 2
    private const val CALL_TYPE_SCREENING = 3
    private const val CATEGORY_MISSED_CALL = "missed_call"

    private val missedPattern = Regex("^\\s*(\\d+\\s+)?missed\\b.*\\bcalls?\\b", RegexOption.IGNORE_CASE)
    private val answerWords = listOf("answer", "accept", "pick up", "pickup")
    private val declineWords = listOf("decline", "reject", "dismiss", "ignore")
    private val appNames = setOf("whatsapp", "whatsapp business")

    // Returns null when the notification is not from WhatsApp or is only a group header.
    fun parse(sbn: StatusBarNotification): Parsed? {
        if (sbn.packageName !in WhatsAppCallManager.PACKAGES) return null
        val notification = sbn.notification ?: return null
        // Group headers (e.g. "3 new messages") are skipped, but WhatsApp marks its call notification itself
        // as the header of its call group, so a call-category header is still read.
        val isGroupSummary = notification.flags and Notification.FLAG_GROUP_SUMMARY != 0
        if (isGroupSummary && notification.category != Notification.CATEGORY_CALL) return null
        val extras = notification.extras ?: return null

        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val text = (extras.getCharSequence(Notification.EXTRA_TEXT)
            ?: extras.getCharSequence(Notification.EXTRA_BIG_TEXT))?.toString()?.trim().orEmpty()
        val lower = "$title $text".lowercase()
        val callType = extras.getInt(EXTRA_CALL_TYPE, 0)
        val isChat = extras.containsKey(Notification.EXTRA_MESSAGES) ||
            notification.category == Notification.CATEGORY_MESSAGE
        val isCallCategory = notification.category == Notification.CATEGORY_CALL

        var answer = pendingIntentExtra(extras, EXTRA_ANSWER_INTENT) ?: findAction(notification, answerWords)
        var decline = pendingIntentExtra(extras, EXTRA_DECLINE_INTENT) ?: findAction(notification, declineWords)

        val kind = when {
            isChat -> Kind.OTHER
            notification.category == CATEGORY_MISSED_CALL -> Kind.MISSED
            missedPattern.containsMatchIn(text) || missedPattern.containsMatchIn(title) -> Kind.MISSED
            callType == CALL_TYPE_INCOMING -> Kind.INCOMING
            callType == CALL_TYPE_ONGOING || callType == CALL_TYPE_SCREENING -> Kind.ONGOING
            isCallCategory && (notification.fullScreenIntent != null || answer != null ||
                "incoming" in lower || "ringing" in lower) -> Kind.INCOMING
            isCallCategory || "ongoing" in lower -> Kind.ONGOING
            else -> Kind.OTHER
        }

        // Most call notifications put Decline first and Answer last when the labels are unknown.
        val actions = notification.actions.orEmpty()
        if (kind == Kind.INCOMING && actions.size >= 2) {
            if (answer == null) answer = actions.last().actionIntent
            if (decline == null) decline = actions.first().actionIntent
        }

        val rawName = callerName(extras, kind, title, text)
        val looksLikeNumber = rawName != null && PhoneNumbers.looksLikePhoneNumber(rawName)
        return Parsed(
            kind = kind,
            name = if (looksLikeNumber) null else rawName,
            number = if (looksLikeNumber) rawName else null,
            isVideo = "video" in lower,
            answerIntent = answer,
            declineIntent = decline,
            contentIntent = notification.contentIntent,
            postedAt = if (notification.`when` > 0) notification.`when` else sbn.postTime,
            isCall = isCallCategory || callType != 0,
        )
    }

    // Picks the caller's name from the notification, skipping generic titles like "WhatsApp".
    private fun callerName(extras: Bundle, kind: Kind, title: String, text: String): String? {
        val person = personName(extras)
        val candidate = when {
            !person.isNullOrBlank() -> person
            kind == Kind.MISSED && missedPattern.containsMatchIn(title) -> text
            else -> title
        }?.trim()
        if (candidate.isNullOrBlank()) return null
        if (candidate.lowercase() in appNames) return null
        if (missedPattern.containsMatchIn(candidate)) return null
        return candidate
    }

    @Suppress("DEPRECATION")
    private fun personName(extras: Bundle): String? {
        val person = extras.get(EXTRA_CALL_PERSON) as? android.app.Person ?: return null
        return person.name?.toString()
    }

    @Suppress("DEPRECATION")
    private fun pendingIntentExtra(extras: Bundle, key: String): PendingIntent? =
        extras.get(key) as? PendingIntent

    // Finds a notification button whose label contains one of the given words.
    private fun findAction(notification: Notification, words: List<String>): PendingIntent? =
        notification.actions.orEmpty().firstOrNull { action ->
            val label = action.title?.toString()?.lowercase().orEmpty()
            words.any { it in label }
        }?.actionIntent
}
