package com.example.titan_sheild

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.provider.Telephony
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import androidx.core.app.NotificationManagerCompat
import org.json.JSONArray
import org.json.JSONObject
import java.util.regex.Pattern

/**
 * Production Android NotificationListenerService for TitanShield Messaging Link Protection.
 * Strictly fulfills Parts 4, 5, 6, 11, 12, 13, 14, 15:
 * - Implements lifecycle hooks: onListenerConnected, onListenerDisconnected, onNotificationRemoved
 * - Tracks connection state (DISCONNECTED, CONNECTING, CONNECTED)
 * - Safe active notification recovery onListenerConnected
 * - Safe rebind onListenerDisconnected without unnecessary foreground services
 * - Positively verifies caller against active default messaging application
 * - Supports modern MessagingStyle and EXTRA_MESSAGES (used by Google Messages on Android 11-16)
 * - Extracts visible URLs from EXTRA_TEXT, EXTRA_BIG_TEXT, MessagingStyle, and other extras
 * - Operates independently of FlutterEngine: delegates to native TitanShieldBackgroundScanner when detached
 * - Records privacy-safe developer diagnostics (no full private SMS text or tokens)
 */
class TitanShieldNotificationListener : NotificationListenerService() {

    enum class ListenerState {
        DISCONNECTED,
        CONNECTING,
        CONNECTED
    }

    companion object {
        private const val TAG = "TitanShieldNotification"
        const val PREFS_NAME = "titanshield_sms_prefs"
        const val KEY_PENDING_QUEUE = "pending_sms_queue"
        const val KEY_DIAGNOSTICS = "diagnostic_data"

        @Volatile
        var connectionState: ListenerState = ListenerState.DISCONNECTED
            private set

        // Strict blacklist of third-party messaging, social, and email apps (Defense-in-depth)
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

        // Known OEM messaging packages for fallback resolution
        private val KNOWN_OEM_MESSAGING_PACKAGES = setOf(
            "com.google.android.apps.messaging", // Google Messages (Pixel, Xiaomi, Moto, Realme, OnePlus)
            "com.samsung.android.messaging",     // Samsung Messages
            "com.android.mms",                   // Stock Android / AOSP
            "com.oppo.mms",                      // Oppo / Realme
            "com.coloros.mms",                   // ColorOS
            "com.vivo.mms",                      // Vivo Funtouch
            "com.huawei.message",                // Huawei EMUI
            "com.lenovo.ideafriend"              // Lenovo
        )

        // URL Regex pattern
        private val URL_PATTERN = Pattern.compile(
            "((https?://|www\\.)[a-zA-Z0-9.-]+(?:\\.[a-zA-Z]{2,})+(?::\\d+)?(?:/[^\\s]*)?)",
            Pattern.CASE_INSENSITIVE
        )

        /**
         * Reliably checks whether Notification Listener access is granted by Android OS.
         */
        fun isNotificationAccessGranted(context: Context): Boolean {
            val pkgName = context.packageName
            try {
                val flat = Settings.Secure.getString(context.contentResolver, "enabled_notification_listeners")
                if (!flat.isNullOrEmpty()) {
                    val names = flat.split(":")
                    for (name in names) {
                        val cn = ComponentName.unflattenFromString(name)
                        if (cn != null && cn.packageName == pkgName) {
                            return true
                        }
                    }
                }
            } catch (e: Exception) {
                Log.w(TAG, "Error checking settings string for notification access: $e")
            }
            return NotificationManagerCompat.getEnabledListenerPackages(context).contains(pkgName)
        }

        /**
         * Resolves the device's actual default messaging application.
         * Combines Telephony API, Intent resolution, and validated OEM fallbacks.
         */
        fun resolveDefaultMessagingPackage(context: Context): String? {
            // 1. Primary: Telephony.Sms.getDefaultSmsPackage
            try {
                val defaultPkg = Telephony.Sms.getDefaultSmsPackage(context)
                if (!defaultPkg.isNullOrBlank()) {
                    return defaultPkg
                }
            } catch (e: Exception) {
                Log.w(TAG, "Telephony.Sms.getDefaultSmsPackage error: $e")
            }

            // 2. Query activity handling SMS_DELIVER_ACTION
            try {
                val intent = Intent(Telephony.Sms.Intents.SMS_DELIVER_ACTION)
                val resolveInfo = context.packageManager.resolveActivity(intent, 0)
                if (resolveInfo?.activityInfo?.packageName != null) {
                    return resolveInfo.activityInfo.packageName
                }
            } catch (e: Exception) {
                Log.w(TAG, "SMS_DELIVER_ACTION query error: $e")
            }

            // 3. Query activity handling smsto:
            try {
                val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:"))
                val resolveInfo = context.packageManager.resolveActivity(intent, 0)
                if (resolveInfo?.activityInfo?.packageName != null) {
                    return resolveInfo.activityInfo.packageName
                }
            } catch (e: Exception) {
                Log.w(TAG, "smsto intent query error: $e")
            }

            return null
        }

        /**
         * Saves privacy-safe diagnostic info for developer troubleshooting.
         * Never records full private message bodies, Firebase tokens, or passwords.
         */
        fun recordDiagnostic(
            context: Context,
            packageName: String,
            channelId: String,
            isDefaultMessaging: Boolean,
            hasTitle: Boolean,
            hasText: Boolean,
            hasBigText: Boolean,
            hasMessagingStyle: Boolean,
            containsUrl: Boolean,
            extractedUrl: String?,
            error: String? = null
        ) {
            try {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val diag = JSONObject()
                diag.put("timestamp", System.currentTimeMillis())
                diag.put("packageName", packageName)
                diag.put("channelId", channelId)
                diag.put("isDefaultMessaging", isDefaultMessaging)
                diag.put("hasTitle", hasTitle)
                diag.put("hasText", hasText)
                diag.put("hasBigText", hasBigText)
                diag.put("hasMessagingStyle", hasMessagingStyle)
                diag.put("containsUrl", containsUrl)
                if (extractedUrl != null) {
                    val safeUrl = if (extractedUrl.length > 40) extractedUrl.substring(0, 37) + "..." else extractedUrl
                    diag.put("lastExtractedUrl", safeUrl)
                }
                if (error != null) {
                    diag.put("lastError", error)
                }
                prefs.edit().putString(KEY_DIAGNOSTICS, diag.toString()).apply()
            } catch (e: Exception) {
                Log.w(TAG, "Failed to record diagnostic: $e")
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        connectionState = ListenerState.CONNECTING
        Log.i(TAG, "TitanShieldNotificationListener created. State: CONNECTING")
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        connectionState = ListenerState.CONNECTED
        Log.i(TAG, "TitanShieldNotificationListener connected. State: CONNECTED")
        // Part 11: Safely inspect active notifications for recovery on listener connection
        recoverActiveNotifications()
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        connectionState = ListenerState.DISCONNECTED
        Log.i(TAG, "TitanShieldNotificationListener disconnected. State: DISCONNECTED")

        // Safe rebind request where Android permits (Android 7.0+)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            try {
                requestRebind(ComponentName(this, TitanShieldNotificationListener::class.java))
            } catch (e: Exception) {
                Log.w(TAG, "Safe requestRebind notice: $e")
            }
        }
    }

    override fun onDestroy() {
        connectionState = ListenerState.DISCONNECTED
        Log.i(TAG, "TitanShieldNotificationListener destroyed. State: DISCONNECTED")
        super.onDestroy()
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        // Handled silently
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return

        // Part 11: Do not process notifications before onListenerConnected()
        if (connectionState != ListenerState.CONNECTED) {
            Log.w(TAG, "Notification received before onListenerConnected. Current state: $connectionState. Ignoring.")
            return
        }

        processStatusBarNotification(sbn)
    }

    /**
     * Safely recovers existing messaging notifications when listener connects/reconnects.
     */
    private fun recoverActiveNotifications() {
        try {
            val active = activeNotifications ?: return
            Log.i(TAG, "Active notification recovery: checking ${active.size} active notifications...")
            for (sbn in active) {
                val pkg = sbn.packageName ?: continue
                if (pkg == applicationContext.packageName) continue
                if (EXCLUDED_PACKAGES.contains(pkg)) continue
                processStatusBarNotification(sbn)
            }
        } catch (e: Exception) {
            Log.w(TAG, "Active notification recovery notice: $e")
        }
    }

    /**
     * Common processing pipeline for any incoming or recovered StatusBarNotification.
     */
    private fun processStatusBarNotification(sbn: StatusBarNotification) {
        val packageName = sbn.packageName ?: return

        // 1. Never process our own TitanShield notifications
        if (packageName == applicationContext.packageName) {
            return
        }

        // 2. Defense-in-depth: Exclude known non-messaging packages
        if (EXCLUDED_PACKAGES.contains(packageName)) {
            return
        }

        // 3. POSITIVE CONDITION: package == actual default messaging application
        val defaultMessagingPackage = resolveDefaultMessagingPackage(applicationContext)
        val isDefaultApp = defaultMessagingPackage != null && packageName == defaultMessagingPackage
        val isOemFallback = defaultMessagingPackage == null && KNOWN_OEM_MESSAGING_PACKAGES.contains(packageName)

        if (!isDefaultApp && !isOemFallback) {
            return
        }

        val notification = sbn.notification ?: return
        val extras = notification.extras ?: return

        val channelId = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notification.channelId ?: "unknown"
        } else {
            "legacy"
        }

        // 4. Robust content extraction (Parts 13 & 18)
        var title = extras.getString(Notification.EXTRA_TITLE)
            ?: extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
            ?: ""

        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString() ?: ""
        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString() ?: ""
        val infoText = extras.getCharSequence(Notification.EXTRA_INFO_TEXT)?.toString() ?: ""
        val summaryText = extras.getCharSequence(Notification.EXTRA_SUMMARY_TEXT)?.toString() ?: ""
        val conversationTitle = extras.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE)?.toString() ?: ""

        val candidateTexts = mutableListOf<String>()
        if (text.isNotBlank()) candidateTexts.add(text)
        if (bigText.isNotBlank()) candidateTexts.add(bigText)
        if (subText.isNotBlank()) candidateTexts.add(subText)
        if (infoText.isNotBlank()) candidateTexts.add(infoText)
        if (summaryText.isNotBlank()) candidateTexts.add(summaryText)

        // Parse MessagingStyle and Notification.EXTRA_MESSAGES (modern Google Messages / Android 11-16)
        var hasMessagingStyle = false
        var messagingSender = ""
        var messagingTimestamp: Long? = null

        try {
            val messages = extras.getParcelableArray(Notification.EXTRA_MESSAGES)
            if (messages != null && messages.isNotEmpty()) {
                hasMessagingStyle = true
                for (i in messages.indices.reversed()) {
                    val msgItem = messages[i]
                    if (msgItem is Bundle) {
                        val msgText = msgItem.getCharSequence("text")?.toString() ?: ""
                        val msgSender = msgItem.getCharSequence("sender")?.toString() ?: ""
                        val msgTime = msgItem.getLong("time", 0L)
                        if (msgText.isNotBlank()) {
                            candidateTexts.add(msgText)
                            if (messagingSender.isBlank() && msgSender.isNotBlank()) {
                                messagingSender = msgSender
                            }
                            if (messagingTimestamp == null && msgTime > 0) {
                                messagingTimestamp = msgTime
                            }
                        }
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && msgItem is Notification.MessagingStyle.Message) {
                        val msgText = msgItem.text?.toString() ?: ""
                        val msgSender = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            msgItem.senderPerson?.name?.toString() ?: msgItem.sender?.toString() ?: ""
                        } else {
                            msgItem.sender?.toString() ?: ""
                        }
                        val msgTime = msgItem.timestamp
                        if (msgText.isNotBlank()) {
                            candidateTexts.add(msgText)
                            if (messagingSender.isBlank() && msgSender.isNotBlank()) {
                                messagingSender = msgSender
                            }
                            if (messagingTimestamp == null && msgTime > 0) {
                                messagingTimestamp = msgTime
                            }
                        }
                    }
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "Error parsing MessagingStyle: $e")
        }

        // Refine sender name
        if (title.isBlank()) {
            title = when {
                messagingSender.isNotBlank() -> messagingSender
                conversationTitle.isNotBlank() -> conversationTitle
                else -> "Messaging"
            }
        }

        // 5. URL Extraction across all candidate texts (Part 20)
        var foundUrl: String? = null
        var relevantExcerpt = ""

        for (candidate in candidateTexts) {
            val matcher = URL_PATTERN.matcher(candidate)
            if (matcher.find()) {
                foundUrl = matcher.group(1)
                relevantExcerpt = candidate
                break
            }
        }

        val containsUrl = foundUrl != null

        // Record diagnostic entry
        recordDiagnostic(
            context = applicationContext,
            packageName = packageName,
            channelId = channelId,
            isDefaultMessaging = true,
            hasTitle = title.isNotBlank(),
            hasText = text.isNotBlank(),
            hasBigText = bigText.isNotBlank(),
            hasMessagingStyle = hasMessagingStyle,
            containsUrl = containsUrl,
            extractedUrl = foundUrl
        )

        if (!containsUrl || foundUrl == null) {
            return
        }

        // 6. Classify sourceType (sms, mms, rcs, messaging_unknown)
        val sourceType = determineSourceType(sbn, extras)

        // 7. Privacy: Truncate excerpt (max 140 chars)
        val truncatedExcerpt = if (relevantExcerpt.length > 140) {
            relevantExcerpt.substring(0, 137) + "..."
        } else {
            relevantExcerpt
        }

        val postTime = messagingTimestamp ?: sbn.postTime

        val eventData = hashMapOf<String, Any>(
            "url" to foundUrl,
            "sender" to title,
            "message" to truncatedExcerpt,
            "messageExcerpt" to truncatedExcerpt,
            "packageName" to packageName,
            "sourceType" to sourceType,
            "timestamp" to postTime,
            "notificationSource" to "NotificationListenerService",
            "status" to "pending",
            "retryCount" to 0
        )

        // 8. Deduplication check (Part 30)
        val dedupeKey = "$packageName|$title|$foundUrl"
        if (TitanShieldBackgroundScanner.isDuplicate(applicationContext, dedupeKey)) {
            Log.i(TAG, "Skipping duplicate messaging notification: $dedupeKey")
            return
        }

        // 9. Dispatch to active Flutter engine if running
        val dispatched = MainActivity.dispatchSmsEvent(eventData)

        // 10. If Flutter engine is detached (UI closed, swiped away, screen locked/off),
        // execute true native background phishing protection! (Parts 3, 4, 6, 7, 8, 9, 10, 14, 15)
        if (!dispatched) {
            Log.i(TAG, "Flutter engine inactive. Initiating native background detection pipeline.")
            TitanShieldBackgroundScanner.processEvent(applicationContext, eventData)
        }
    }

    /**
     * Determines whether notification metadata indicates SMS, MMS, or RCS.
     */
    private fun determineSourceType(sbn: StatusBarNotification, extras: Bundle): String {
        val channelId = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            sbn.notification.channelId?.lowercase() ?: ""
        } else {
            ""
        }
        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()?.lowercase() ?: ""

        if (channelId.contains("rcs") || channelId.contains("chat") ||
            subText.contains("rcs") || subText.contains("chat")) {
            return "rcs"
        }
        if (channelId.contains("mms") || subText.contains("mms")) {
            return "mms"
        }
        if (channelId.contains("sms") || subText.contains("sms")) {
            return "sms"
        }
        return "messaging_unknown"
    }
}
