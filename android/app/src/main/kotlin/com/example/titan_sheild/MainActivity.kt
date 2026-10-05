package com.example.titan_sheild

import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterFragmentActivity() {

    companion object {
        const val CHANNEL_NAME = "com.titanshield.app/sms_protection"
        private const val PREFS_NAME = "titanshield_sms_prefs"
        private const val KEY_PENDING_QUEUE = "pending_sms_queue"
        private const val KEY_BACKGROUND_SCANS = "titanshield_background_scans"
        private const val KEY_DIAGNOSTICS = "diagnostic_data"

        private var methodChannel: MethodChannel? = null
        private var pendingLaunchPayload: String? = null

        /**
         * Dispatches an incoming messaging notification event to the active Flutter engine.
         * Returns true if successfully delivered, false if Flutter is not attached.
         */
        fun dispatchSmsEvent(data: Map<String, Any>): Boolean {
            val channel = methodChannel
            return if (channel != null) {
                channel.invokeMethod("onSmsReceived", data)
                true
            } else {
                false
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        if (intent == null) return
        val payload = intent.getStringExtra("payload")
        if (!payload.isNullOrBlank()) {
            pendingLaunchPayload = payload
            methodChannel?.invokeMethod("onNativeNotificationTap", payload)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val ctx: Context = this
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        methodChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                // Reliable OS check for notification access permission
                "isNotificationAccessGranted" -> {
                    val isGranted = TitanShieldNotificationListener.isNotificationAccessGranted(ctx)
                    result.success(isGranted)
                }

                // Check whether the NotificationListenerService lifecycle is CONNECTED
                "isNotificationListenerConnected" -> {
                    val isConnected = TitanShieldNotificationListener.connectionState ==
                            TitanShieldNotificationListener.ListenerState.CONNECTED
                    result.success(isConnected)
                }

                // Launch Android notification listener settings screen
                "openNotificationAccessSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        ctx.startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SETTINGS_ERROR", e.localizedMessage, null)
                    }
                }

                // Resolve device's default messaging application
                "getDefaultSmsPackage" -> {
                    val defaultSms = TitanShieldNotificationListener.resolveDefaultMessagingPackage(ctx)
                        ?: "Unknown"
                    result.success(defaultSms)
                }

                // Drain durable local pending queue captured while Flutter was closed/backgrounded
                "drainPendingSms" -> {
                    try {
                        val prefs = ctx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        val rawJson = prefs.getString(KEY_PENDING_QUEUE, "[]") ?: "[]"
                        val jsonArray = JSONArray(rawJson)
                        val list = mutableListOf<Map<String, Any>>()

                        for (i in 0 until jsonArray.length()) {
                            val obj = jsonArray.getJSONObject(i)
                            val map = mutableMapOf<String, Any>()
                            val keys = obj.keys()
                            while (keys.hasNext()) {
                                val key = keys.next()
                                map[key] = obj.get(key)
                            }
                            list.add(map)
                        }

                        // Clear drained items
                        val editor = prefs.edit()
                        editor.remove(KEY_PENDING_QUEUE)
                        editor.apply()
                        result.success(list)
                    } catch (e: Exception) {
                        result.success(emptyList<Map<String, Any>>())
                    }
                }

                // Drain completed background scans produced while Flutter UI was inactive
                "drainBackgroundScans" -> {
                    try {
                        val prefs = ctx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        val rawJson = prefs.getString(KEY_BACKGROUND_SCANS, "[]") ?: "[]"
                        val jsonArray = JSONArray(rawJson)
                        val list = mutableListOf<String>()

                        for (i in 0 until jsonArray.length()) {
                            list.add(jsonArray.get(i).toString())
                        }

                        // Clear drained background scans
                        val editor = prefs.edit()
                        editor.remove(KEY_BACKGROUND_SCANS)
                        editor.apply()
                        result.success(list)
                    } catch (e: Exception) {
                        result.success(emptyList<String>())
                    }
                }

                // Retrieve pending queue count for Security Diagnostics
                "getPendingQueueCount" -> {
                    try {
                        val prefs = ctx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        val rawJson = prefs.getString(KEY_PENDING_QUEUE, "[]") ?: "[]"
                        val jsonArray = JSONArray(rawJson)
                        result.success(jsonArray.length())
                    } catch (e: Exception) {
                        result.success(0)
                    }
                }

                // Check battery optimization exemption state
                "isBatteryOptimizationIgnored" -> {
                    val pm = ctx.getSystemService(Context.POWER_SERVICE) as? PowerManager
                    val isIgnored = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        pm?.isIgnoringBatteryOptimizations(ctx.packageName) ?: false
                    } else {
                        true
                    }
                    result.success(isIgnored)
                }

                // Guide user to Battery Optimization settings
                "requestIgnoreBatteryOptimizations" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            ctx.startActivity(intent)
                            result.success(true)
                        } else {
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        result.error("SETTINGS_ERROR", e.localizedMessage, null)
                    }
                }

                // Retrieve notification launch payload if app was opened via native threat alert
                "getNativeLaunchPayload" -> {
                    val p = pendingLaunchPayload
                    pendingLaunchPayload = null
                    result.success(p)
                }

                // Retrieve privacy-safe developer diagnostics
                "getDiagnostics" -> {
                    try {
                        val prefs = ctx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        val rawJson = prefs.getString(KEY_DIAGNOSTICS, "{}") ?: "{}"
                        val obj = JSONObject(rawJson)
                        val map = mutableMapOf<String, Any>()
                        val keys = obj.keys()
                        while (keys.hasNext()) {
                            val key = keys.next()
                            map[key] = obj.get(key)
                        }
                        // Add background detection telemetry
                        map["lastUrlDetectionTimestamp"] = prefs.getLong("last_url_detection_timestamp", 0L)
                        map["lastScanStatus"] = prefs.getString("last_scan_status", "IDLE") ?: "IDLE"
                        result.success(map)
                    } catch (e: Exception) {
                        result.success(emptyMap<String, Any>())
                    }
                }

                // Clear diagnostics
                "clearDiagnostics" -> {
                    try {
                        val prefs = ctx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                        val editor = prefs.edit()
                        editor.remove(KEY_DIAGNOSTICS)
                        editor.remove("last_url_detection_timestamp")
                        editor.remove("last_scan_status")
                        editor.apply()
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        methodChannel = null
        super.onDestroy()
    }
}
