package com.example.titan_sheild

import android.app.Notification
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.provider.Telephony
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

/**
 * Android NotificationListenerService for TitanShield Messaging Link Protection.
 * Strictly conforms to Parts 5, 6, 7, 8, 9, 23 & 24:
 * - Monitors notifications posted by the user's default messaging application
 *   (covering SMS, MMS, and RCS when exposed via notifications).
 * - Does NOT directly read SMS/MMS/RCS databases (technically impossible via NotificationListenerService).
 * - Dynamically resolves the user's active/default messaging app as the primary trusted source.
 * - STRICTLY rejects WhatsApp, Telegram, Instagram, Messenger, Signal, Discord, Gmail, Outlook, etc.
 * - Classifies sourceType (sms, mms, rcs, messaging_unknown) strictly based on Android notification metadata.
 * - Fails safe if notification source is not verified as the default messaging application.
 * - Extracts sender, URL, and a privacy-safe short excerpt without uploading or storing full message bodies.
 */
class TitanShieldNotificationListener : NotificationListenerService() {

    companion object {
        private const val TAG = "TitanShieldNotification"
        private const val PREFS_NAME = "titanshield_sms_prefs"
        private const val KEY_PENDING_QUEUE = "pending_sms_queue"

        // Strict blacklist of third-party messaging, social, and email apps that MUST NEVER be scanned
        private val EXCLUDED_PACKAGES = setOf(
            "com.whatsapp",
            "com.whatsapp.w4b",
            "org.telegram.messenger",
            "org.telegram.messenger.web",
            "com.instagram.android",
            "com.facebook.orca", // Messenger
            "com.facebook.katana",
            "org.thoughtcrime.securesms", // Signal
            "com.discord",
            "com.google.android.gm", // Gmail
            "com.microsoft.office.outlook",
            "com.slack",
            "com.skype.raider",
            "com.twitter.android",
            "com.viber.voip",
            "com.snapchat.android",
            "jp.naver.line.android",
            "com.tencent.mm"
        )

        // Known OEM default messaging packages (used solely as validated fallback when system default API returns null)
        private val KNOWN_OEM_MESSAGING_PACKAGES = setOf(
            "com.google.android.apps.messaging", // Google Messages (AOSP / Pixel / Xiaomi / Moto / OnePlus)
            "com.samsung.android.messaging",     // Samsung Messages
            "com.android.mms",                   // Stock Android / AOSP
            "com.oppo.mms",                      // Oppo / Realme
            "com.coloros.mms",                   // ColorOS
            "com.vivo.mms",                      // Vivo Funtouch
            "com.huawei.message",                // Huawei EMUI
            "com.lenovo.ideafriend"              // Lenovo
        )
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return

        val packageName = sbn.packageName ?: return

        // 1. Never process our own TitanShield notifications
        if (packageName == applicationContext.packageName) {
            return
        }

        // 2. STRICT NON-MESSAGING FILTER (WhatsApp, Telegram, Instagram, Messenger, Gmail, etc.)
        if (EXCLUDED_PACKAGES.contains(packageName)) {
            Log.d(TAG, "Ignoring excluded application notification: $packageName")
            return
        }

        // 3. DYNAMIC DEFAULT MESSAGING APP RESOLUTION
        // The user's active/default messaging app takes precedence.
        val defaultMessagingPackage = try {
            Telephony.Sms.getDefaultSmsPackage(applicationContext)
        } catch (e: Exception) {
            null
        }

        val isDefaultApp = defaultMessagingPackage != null && packageName == defaultMessagingPackage
        val isOemFallback = defaultMessagingPackage == null && KNOWN_OEM_MESSAGING_PACKAGES.contains(packageName)

        if (!isDefaultApp && !isOemFallback) {
            // FAIL SAFE: If package identity cannot be confirmed as the default messaging application, IGNORE
            return
        }

        Log.i(TAG, "Processing verified default messaging notification from: $packageName (default: $defaultMessagingPackage)")

        // 4. Extract visible notification content
        val notification = sbn.notification ?: return
        val extras = notification.extras ?: return

        val title = extras.getString(Notification.EXTRA_TITLE)
            ?: extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
            ?: "Message"

        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
            ?: extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
            ?: ""

        if (text.isEmpty()) {
            return
        }

        // 5. Pre-check: Does text contain a web link? (http, https, or www.)
        val hasLink = text.contains("http://", ignoreCase = true) ||
                      text.contains("https://", ignoreCase = true) ||
                      text.contains("www.", ignoreCase = true)

        if (!hasLink) {
            // No URL found in notification, skip safely
            return
        }

        // 6. CLASSIFY SOURCE TYPE (sms, mms, rcs, messaging_unknown)
        // Strictly inspect reliable Android notification metadata (channelId and EXTRA_SUB_TEXT).
        // Never guess from message content.
        val sourceType = determineSourceType(sbn, extras)

        // 7. Privacy: Truncate message excerpt to max 140 characters
        val truncatedExcerpt = if (text.length > 140) text.substring(0, 137) + "..." else text
        val postTime = sbn.postTime

        val eventData = hashMapOf<String, Any>(
            "sender" to title,
            "message" to truncatedExcerpt,
            "packageName" to packageName,
            "sourceType" to sourceType,
            "timestamp" to postTime
        )

        // 8. Dispatch to Flutter
        val dispatched = MainActivity.dispatchSmsEvent(eventData)

        // 9. If Flutter is detached or in background, enqueue to pending storage for safe offline processing
        if (!dispatched) {
            enqueuePendingSms(applicationContext, eventData)
        }
    }

    /**
     * Determines whether the notification represents SMS, MMS, or RCS
     * based strictly on Android notification channel ID and subtext metadata.
     */
    private fun determineSourceType(sbn: StatusBarNotification, extras: Bundle): String {
        val channelId = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            sbn.notification.channelId?.lowercase() ?: ""
        } else {
            ""
        }
        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()?.lowercase() ?: ""

        // Check for RCS / Chat
        if (channelId.contains("rcs") || channelId.contains("chat") ||
            subText.contains("rcs") || subText.contains("chat")) {
            return "rcs"
        }

        // Check for MMS
        if (channelId.contains("mms") || subText.contains("mms")) {
            return "mms"
        }

        // Check for SMS
        if (channelId.contains("sms") || subText.contains("sms")) {
            return "sms"
        }

        // If metadata does not explicitly specify protocol, do not guess
        return "messaging_unknown"
    }

    private fun enqueuePendingSms(context: Context, data: Map<String, Any>) {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val existingJson = prefs.getString(KEY_PENDING_QUEUE, "[]") ?: "[]"
            val array = JSONArray(existingJson)

            val obj = JSONObject()
            for ((key, value) in data) {
                obj.put(key, value)
            }
            array.put(obj)

            prefs.edit().putString(KEY_PENDING_QUEUE, array.toString()).apply()
            Log.d(TAG, "Enqueued pending messaging notification to local offline buffer. Total: ${array.length()}")
        } catch (e: Exception) {
            Log.e(TAG, "Error enqueuing pending notification: $e")
        }
    }
}
