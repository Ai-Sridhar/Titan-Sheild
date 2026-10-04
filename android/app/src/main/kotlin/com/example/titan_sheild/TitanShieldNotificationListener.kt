package com.example.titan_sheild

import android.app.Notification
import android.content.Context
import android.provider.Telephony
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

/**
 * Android NotificationListenerService for TitanShield SMS Link Protection.
 * Strictly conforms to Parts 4, 5, 6, 7, 25, 26, 28 & 29:
 * - Monitors SMS notifications ONLY.
 * - Dynamically resolves the user's active/default SMS app.
 * - STRICTLY rejects WhatsApp, Telegram, Instagram, Messenger, Signal, Discord, Gmail, Outlook, etc.
 * - Fails safe if notification source is not verified SMS.
 * - Extracts sender and message excerpt without storing or transmitting sensitive full message content.
 */
class TitanShieldNotificationListener : NotificationListenerService() {

    companion object {
        private const val TAG = "TitanShieldNotification"
        private const val PREFS_NAME = "titanshield_sms_prefs"
        private const val KEY_PENDING_QUEUE = "pending_sms_queue"

        // Strict blacklist of messaging and email apps that MUST NEVER be scanned
        private val NON_SMS_PACKAGES = setOf(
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

        // Known default SMS packages across OEM Android distributions
        private val KNOWN_SMS_PACKAGES = setOf(
            "com.google.android.apps.messaging", // Google Messages (AOSP / Pixel / Xiaomi / Moto / OnePlus)
            "com.samsung.android.messaging",     // Samsung Messages
            "com.android.mms",                   // Stock Android / AOSP / older OEM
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

        // 2. STRICT NON-SMS FILTER (Parts 4 & 25)
        // If from WhatsApp, Telegram, Instagram, Messenger, etc., IGNORE COMPLETELY.
        if (NON_SMS_PACKAGES.contains(packageName)) {
            Log.d(TAG, "Ignoring non-SMS messaging notification from: $packageName")
            return
        }

        // 3. VERIFY SMS SOURCE (Parts 5 & 6)
        // Determine active/default SMS app dynamically
        val defaultSmsPackage = try {
            Telephony.Sms.getDefaultSmsPackage(applicationContext)
        } catch (e: Exception) {
            null
        }

        val isDefaultSms = defaultSmsPackage != null && packageName == defaultSmsPackage
        val isKnownSms = KNOWN_SMS_PACKAGES.contains(packageName)

        if (!isDefaultSms && !isKnownSms) {
            // FAIL SAFE: Not confirmed to be an SMS application
            return
        }

        Log.i(TAG, "Processing verified SMS notification from: $packageName (default: $defaultSmsPackage)")

        // 4. Extract visible notification content
        val notification = sbn.notification ?: return
        val extras = notification.extras ?: return

        val title = extras.getString(Notification.EXTRA_TITLE)
            ?: extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
            ?: "SMS"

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
            // No URL found in SMS, no action needed
            return
        }

        // 6. Privacy: Truncate message excerpt to max 160 characters
        val truncatedExcerpt = if (text.length > 160) text.substring(0, 157) + "..." else text
        val postTime = sbn.postTime

        val eventData = hashMapOf<String, Any>(
            "sender" to title,
            "message" to truncatedExcerpt,
            "packageName" to packageName,
            "timestamp" to postTime
        )

        // 7. Dispatch to Flutter
        val dispatched = MainActivity.dispatchSmsEvent(eventData)

        // 8. If Flutter is detached or in background, enqueue to pending storage for safe offline processing
        if (!dispatched) {
            enqueuePendingSms(applicationContext, eventData)
        }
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
            Log.d(TAG, "Enqueued pending SMS to local offline buffer. Total: ${array.length()}")
        } catch (e: Exception) {
            Log.e(TAG, "Error enqueuing pending SMS: $e")
        }
    }
}
