package com.example.titan_sheild

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.google.android.gms.tasks.Tasks
import com.google.firebase.auth.FirebaseAuth
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL
import java.util.UUID
import java.util.concurrent.TimeUnit

/**
 * Native background phishing protection scanner for TitanShield.
 * Operates independently of FlutterEngine, UI, or recent-app state.
 *
 * Architecture:
 * Notification posted -> Background Scanner -> Dedupe check -> Firebase ID token ->
 * Real Hugging Face ML API -> Local Persistence -> Native Threat Notification.
 *
 * If offline or auth temporarily unready:
 * Enqueues to durable local queue and schedules WorkManager constraint-based retry.
 */
object TitanShieldBackgroundScanner {

    private const val TAG = "TitanShieldBgScanner"
    const val PREFS_NAME = "titanshield_sms_prefs"
    const val KEY_PENDING_QUEUE = "pending_sms_queue"
    const val KEY_BACKGROUND_SCANS = "titanshield_background_scans"
    const val KEY_DEDUPE_CACHE = "titanshield_dedupe_cache"
    const val KEY_LAST_URL_DETECTION = "last_url_detection_timestamp"
    const val KEY_LAST_SCAN_STATUS = "last_scan_status"

    private const val PRODUCTION_API_URL = "https://ai-sridhar-titanshield-api.hf.space/api/v1/scan"
    private const val CHANNEL_ID = "titanshield_security_alerts"
    private const val CHANNEL_NAME = "TitanShield Security Alerts"
    private const val DEDUPE_WINDOW_MS = 30 * 60 * 1000L // 30 minutes

    private val backgroundScope = CoroutineScope(Dispatchers.IO)

    /**
     * Checks if a detection event is a duplicate within the 30-minute window.
     */
    @Synchronized
    fun isDuplicate(context: Context, dedupeKey: String): Boolean {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_DEDUPE_CACHE, "{}") ?: "{}"
            val obj = JSONObject(raw)
            val now = System.currentTimeMillis()

            // Prune expired entries
            val keysToRemove = mutableListOf<String>()
            val keys = obj.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                val ts = obj.optLong(k, 0L)
                if (now - ts > DEDUPE_WINDOW_MS) {
                    keysToRemove.add(k)
                }
            }
            for (k in keysToRemove) {
                obj.remove(k)
            }

            if (obj.has(dedupeKey)) {
                val existingTs = obj.getLong(dedupeKey)
                if (now - existingTs < DEDUPE_WINDOW_MS) {
                    prefs.edit().putString(KEY_DEDUPE_CACHE, obj.toString()).apply()
                    return true
                }
            }

            // Mark as seen
            obj.put(dedupeKey, now)
            prefs.edit().putString(KEY_DEDUPE_CACHE, obj.toString()).apply()
        } catch (e: Exception) {
            Log.w(TAG, "Dedupe check error: $e")
        }
        return false
    }

    /**
     * Asynchronously process a messaging event natively.
     */
    fun processEvent(context: Context, eventData: Map<String, Any>) {
        val url = eventData["url"]?.toString()?.trim() ?: return
        val sender = eventData["sender"]?.toString() ?: "Messaging"
        val packageName = eventData["packageName"]?.toString() ?: ""
        val dedupeKey = "$packageName|$sender|$url"

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putLong(KEY_LAST_URL_DETECTION, System.currentTimeMillis()).apply()

        if (isDuplicate(context, dedupeKey)) {
            Log.i(TAG, "Skipping duplicate URL detection within 30m window: $url")
            return
        }

        backgroundScope.launch {
            scanUrlNatively(context, eventData)
        }
    }

    /**
     * Native scan pipeline:
     * 1. Get Firebase ID token
     * 2. Send POST to Hugging Face backend
     * 3. Persist scan result
     * 4. Show native threat notification if threat detected
     */
    suspend fun scanUrlNatively(context: Context, eventData: Map<String, Any>): Boolean {
        val urlStr = eventData["url"]?.toString()?.trim() ?: return false
        val sender = eventData["sender"]?.toString() ?: "Messaging"
        val sourceType = eventData["sourceType"]?.toString() ?: "messaging_unknown"
        val excerpt = eventData["messageExcerpt"]?.toString() ?: eventData["message"]?.toString() ?: ""

        Log.i(TAG, "Starting native background scan for: $urlStr")

        // 1. Obtain Firebase authentication token
        val firebaseAuth = try {
            FirebaseAuth.getInstance()
        } catch (e: Exception) {
            Log.w(TAG, "FirebaseAuth getInstance failed: $e")
            null
        }

        val currentUser = firebaseAuth?.currentUser
        if (currentUser == null) {
            Log.w(TAG, "Firebase user not authenticated in native context. Enqueuing event durably.")
            enqueuePendingEvent(context, eventData, "Firebase session unavailable")
            recordScanStatus(context, "QUEUED: Auth unavailable")
            scheduleWorkManagerRetry(context)
            return false
        }

        var idToken: String? = null
        try {
            val tokenTask = currentUser.getIdToken(false)
            val result = withContext(Dispatchers.IO) {
                Tasks.await(tokenTask, 10, TimeUnit.SECONDS)
            }
            idToken = result?.token
        } catch (e: Exception) {
            Log.w(TAG, "Failed to retrieve Firebase ID token: $e")
        }

        if (idToken.isNullOrBlank()) {
            Log.w(TAG, "Retrieved token is blank. Enqueuing event durably.")
            enqueuePendingEvent(context, eventData, "Failed to obtain ID token")
            recordScanStatus(context, "QUEUED: Token unready")
            scheduleWorkManagerRetry(context)
            return false
        }

        // 2. Perform HTTP POST to Hugging Face ML API
        val scanResultJson = try {
            withContext(Dispatchers.IO) {
                executeScanRequest(urlStr, idToken)
            }
        } catch (e: Exception) {
            Log.w(TAG, "Native HTTP scan request failed: $e. Enqueuing for WorkManager retry.")
            enqueuePendingEvent(context, eventData, "Network error: ${e.message}")
            recordScanStatus(context, "QUEUED: Network error")
            scheduleWorkManagerRetry(context)
            return false
        }

        if (scanResultJson == null) {
            Log.w(TAG, "Empty scan response received. Enqueuing.")
            enqueuePendingEvent(context, eventData, "Empty scan response")
            recordScanStatus(context, "QUEUED: Empty response")
            scheduleWorkManagerRetry(context)
            return false
        }

        // 3. Enrich scan result with messaging metadata
        try {
            scanResultJson.put("scanSource", "notification")
            scanResultJson.put("sourceType", sourceType)
            scanResultJson.put("sender", sender)
            scanResultJson.put("messageExcerpt", excerpt)

            // Persist scan locally so Flutter reads it on cold start or app resume
            persistCompletedScan(context, scanResultJson)
            recordScanStatus(context, "SUCCESS: ${scanResultJson.optString("risk_level", "Unknown")}")

            // 4. Evaluate threat condition
            val isPhishing = scanResultJson.optBoolean("is_phishing", false)
            val riskScore = scanResultJson.optInt("risk_score", 0)
            val riskLevel = scanResultJson.optString("risk_level", "Low")
            val prediction = scanResultJson.optString("prediction", "legitimate")

            val isThreat = isPhishing || riskScore >= 35 ||
                    riskLevel.equals("high", ignoreCase = true) ||
                    riskLevel.equals("critical", ignoreCase = true) ||
                    riskLevel.equals("medium", ignoreCase = true) ||
                    prediction.equals("phishing", ignoreCase = true)

            if (isThreat) {
                Log.w(TAG, "Threat detected natively! Posting high-importance alert notification: $urlStr")
                val scanId = scanResultJson.optString("id", UUID.randomUUID().toString())
                showNativeThreatNotification(
                    context = context,
                    url = urlStr,
                    sender = sender,
                    riskLevel = riskLevel,
                    riskScore = riskScore,
                    sourceType = sourceType,
                    messageExcerpt = excerpt,
                    scanId = scanId
                )
            } else {
                Log.i(TAG, "URL verified safe natively: $urlStr. Recorded without alerting.")
            }
            return true
        } catch (e: Exception) {
            Log.e(TAG, "Error handling scan result: $e", e)
            return false
        }
    }

    /**
     * Executes the HTTP POST request to Hugging Face backend.
     */
    private fun executeScanRequest(targetUrl: String, bearerToken: String): JSONObject? {
        val endpoint = URL(PRODUCTION_API_URL)
        val conn = endpoint.openConnection() as HttpURLConnection
        conn.requestMethod = "POST"
        conn.connectTimeout = 15000
        conn.readTimeout = 15000
        conn.doInput = true
        conn.doOutput = true
        conn.setRequestProperty("Content-Type", "application/json")
        conn.setRequestProperty("Accept", "application/json")
        conn.setRequestProperty("Authorization", "Bearer $bearerToken")

        val requestPayload = JSONObject()
        requestPayload.put("url", targetUrl)
        requestPayload.put("source", "notification")

        OutputStreamWriter(conn.outputStream, "UTF-8").use { writer ->
            writer.write(requestPayload.toString())
            writer.flush()
        }

        val responseCode = conn.responseCode
        if (responseCode == 200) {
            val reader = BufferedReader(InputStreamReader(conn.inputStream, "UTF-8"))
            val responseStr = reader.use { it.readText() }
            return JSONObject(responseStr)
        } else {
            val errReader = conn.errorStream?.let { BufferedReader(InputStreamReader(it, "UTF-8")) }
            val errStr = errReader?.use { it.readText() } ?: ""
            Log.w(TAG, "API error: HTTP $responseCode: $errStr")
            throw Exception("HTTP $responseCode: $errStr")
        }
    }

    /**
     * Posts the high-importance native threat notification using the official TitanShield icon.
     */
    fun showNativeThreatNotification(
        context: Context,
        url: String,
        sender: String,
        riskLevel: String,
        riskScore: Int,
        sourceType: String,
        messageExcerpt: String,
        scanId: String
    ) {
        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        // Create notification channel if Android 8.0+
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Instant alerts for detected malicious and suspicious links in SMS"
                enableLights(true)
                lightColor = Color.RED
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 250, 250, 250)
            }
            notificationManager.createNotificationChannel(channel)
        }

        val sourceLabel = when (sourceType.lowercase()) {
            "sms" -> "SMS"
            "mms" -> "MMS"
            "rcs" -> "RCS"
            else -> "Messaging"
        }

        val payloadObj = JSONObject().apply {
            put("type", "threat_alert")
            put("url", url)
            put("sender", sender)
            put("risk_level", riskLevel)
            put("risk_score", riskScore)
            put("source_type", sourceType)
            put("scan_id", scanId)
            put("timestamp", System.currentTimeMillis().toString())
        }
        val payloadStr = payloadObj.toString()

        val intent = Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            putExtra("payload", payloadStr)
            putExtra("scan_id", scanId)
            putExtra("url", url)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }

        val pendingIntent = PendingIntent.getActivity(
            context,
            (System.currentTimeMillis() % 100000).toInt(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val cleanSender = if (sender.isNotBlank()) sender else "Unknown Sender"
        val truncatedExcerpt = if (messageExcerpt.length > 140) {
            messageExcerpt.substring(0, 137) + "..."
        } else {
            messageExcerpt
        }

        val bigText = StringBuilder().apply {
            append("Suspicious link detected in your messages\n\n")
            append("Source:\n$sourceLabel\n\n")
            append("From:\n$cleanSender\n\n")
            append("Link:\n$url\n\n")
            append("Risk:\n${riskLevel.uppercase()} ($riskScore/100)\n\n")
            append("Message:\n\"$truncatedExcerpt\"")
        }.toString()

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_titanshield_notification)
            .setColor(Color.parseColor("#EF4444"))
            .setContentTitle("🛡️ TitanShield Threat Detected")
            .setContentText("From: $cleanSender | Risk: ${riskLevel.uppercase()}")
            .setStyle(
                NotificationCompat.BigTextStyle()
                    .bigText(bigText)
                    .setBigContentTitle("🛡️ TitanShield Threat Detected")
                    .setSummaryText("Messaging Link Protection")
            )
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .setDefaults(NotificationCompat.DEFAULT_ALL)

        val notificationId = (System.currentTimeMillis() % 100000).toInt()
        NotificationManagerCompat.from(context).notify(notificationId, builder.build())
    }

    /**
     * Persists completed scan locally in titanshield_sms_prefs and FlutterSharedPreferences.
     */
    @Synchronized
    fun persistCompletedScan(context: Context, scanJson: JSONObject) {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_BACKGROUND_SCANS, "[]") ?: "[]"
            val array = JSONArray(raw)

            // Prepend new scan (keep max 50)
            val newArray = JSONArray()
            newArray.put(scanJson)
            for (i in 0 until Math.min(array.length(), 49)) {
                newArray.put(array.get(i))
            }
            prefs.edit().putString(KEY_BACKGROUND_SCANS, newArray.toString()).apply()

            // Also synchronize with FlutterSharedPreferences so ScanRepository immediately finds it
            try {
                val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                val flutterRaw = flutterPrefs.getString("flutter.titanshield_recent_scans", null)
                val list = if (flutterRaw != null) JSONArray(flutterRaw) else JSONArray()
                val updatedFlutterList = JSONArray()
                updatedFlutterList.put(scanJson.toString())
                for (i in 0 until Math.min(list.length(), 49)) {
                    updatedFlutterList.put(list.get(i))
                }
                flutterPrefs.edit().putString("flutter.titanshield_recent_scans", updatedFlutterList.toString()).apply()
            } catch (fe: Exception) {
                Log.w(TAG, "FlutterSharedPreferences sync notice: $fe")
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error persisting completed scan: $e")
        }
    }

    /**
     * Enqueues an event into the durable local pending queue.
     */
    @Synchronized
    fun enqueuePendingEvent(context: Context, eventData: Map<String, Any>, reason: String) {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_PENDING_QUEUE, "[]") ?: "[]"
            val array = JSONArray(raw)

            val obj = JSONObject()
            for ((k, v) in eventData) {
                obj.put(k, v)
            }
            obj.put("createdAt", System.currentTimeMillis())
            obj.put("lastError", reason)
            obj.put("retryCount", (obj.optInt("retryCount", 0)) + 1)

            array.put(obj)
            prefs.edit().putString(KEY_PENDING_QUEUE, array.toString()).apply()
            Log.d(TAG, "Enqueued to durable pending queue: ${array.length()} total items.")
        } catch (e: Exception) {
            Log.e(TAG, "Error enqueuing event: $e")
        }
    }

    /**
     * Records recent scan telemetry for Security Diagnostics screen.
     */
    private fun recordScanStatus(context: Context, status: String) {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().putString(KEY_LAST_SCAN_STATUS, status).apply()
        } catch (e: Exception) {}
    }

    /**
     * Schedules a WorkManager retry when network is available.
     */
    fun scheduleWorkManagerRetry(context: Context) {
        try {
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .build()

            val workRequest = OneTimeWorkRequestBuilder<TitanShieldQueueWorker>()
                .setConstraints(constraints)
                .build()

            WorkManager.getInstance(context).enqueue(workRequest)
            Log.i(TAG, "Enqueued WorkManager queue worker with CONNECTED network constraint.")
        } catch (e: Exception) {
            Log.w(TAG, "Failed to schedule WorkManager retry: $e")
        }
    }
}

/**
 * Android WorkManager CoroutineWorker for processing pending offline messaging scans.
 */
class TitanShieldQueueWorker(
    private val appContext: Context,
    workerParams: WorkerParameters
) : CoroutineWorker(appContext, workerParams) {

    override suspend fun doWork(): Result = withContext(Dispatchers.IO) {
        Log.i("TitanShieldQueueWorker", "WorkManager worker running to process pending scan queue...")
        try {
            val prefs = appContext.getSharedPreferences(
                TitanShieldBackgroundScanner.PREFS_NAME,
                Context.MODE_PRIVATE
            )
            val raw = prefs.getString(TitanShieldBackgroundScanner.KEY_PENDING_QUEUE, "[]") ?: "[]"
            val array = JSONArray(raw)
            if (array.length() == 0) {
                return@withContext Result.success()
            }

            val remaining = JSONArray()
            for (i in 0 until array.length()) {
                val item = array.getJSONObject(i)
                val map = mutableMapOf<String, Any>()
                val keys = item.keys()
                while (keys.hasNext()) {
                    val k = keys.next()
                    map[k] = item.get(k)
                }

                val success = TitanShieldBackgroundScanner.scanUrlNatively(appContext, map)
                if (!success) {
                    val retries = item.optInt("retryCount", 0)
                    if (retries < 5) {
                        item.put("retryCount", retries + 1)
                        remaining.put(item)
                    } else {
                        Log.w("TitanShieldQueueWorker", "Max retries reached for queued item; dropping.")
                    }
                }
            }

            prefs.edit().putString(TitanShieldBackgroundScanner.KEY_PENDING_QUEUE, remaining.toString()).apply()

            if (remaining.length() > 0) {
                return@withContext Result.retry()
            }
            return@withContext Result.success()
        } catch (e: Exception) {
            Log.e("TitanShieldQueueWorker", "Error processing queue in worker: $e")
            return@withContext Result.retry()
        }
    }
}
