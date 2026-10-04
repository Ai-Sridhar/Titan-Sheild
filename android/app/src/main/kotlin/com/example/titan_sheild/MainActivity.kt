package com.example.titan_sheild

import android.content.Context
import android.content.Intent
import android.provider.Settings
import android.provider.Telephony
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterActivity() {

    companion object {
        const val CHANNEL_NAME = "com.titanshield.app/sms_protection"
        private const val PREFS_NAME = "titanshield_sms_prefs"
        private const val KEY_PENDING_QUEUE = "pending_sms_queue"

        private var methodChannel: MethodChannel? = null

        /**
         * Dispatches an SMS notification event to the active Flutter engine.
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

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        methodChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "isNotificationAccessGranted" -> {
                    val packageName = context.packageName
                    val enabledListeners = NotificationManagerCompat.getEnabledListenerPackages(context)
                    val isGranted = enabledListeners.contains(packageName)
                    result.success(isGranted)
                }

                "openNotificationAccessSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        context.startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SETTINGS_ERROR", e.localizedMessage, null)
                    }
                }

                "getDefaultSmsPackage" -> {
                    val defaultSms = try {
                        Telephony.Sms.getDefaultSmsPackage(context) ?: "Unknown"
                    } catch (e: Exception) {
                        "Unknown"
                    }
                    result.success(defaultSms)
                }

                "drainPendingSms" -> {
                    try {
                        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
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
                        prefs.edit().remove(KEY_PENDING_QUEUE).apply()
                        result.success(list)
                    } catch (e: Exception) {
                        result.success(emptyList<Map<String, Any>>())
                    }
                }

                "simulateSms" -> {
                    val sender = call.argument<String>("sender") ?: "BANK"
                    val message = call.argument<String>("message") ?: ""
                    val sourceType = call.argument<String>("sourceType") ?: "sms"
                    val eventData = hashMapOf<String, Any>(
                        "sender" to sender,
                        "message" to message,
                        "sourceType" to sourceType,
                        "packageName" to (Telephony.Sms.getDefaultSmsPackage(context) ?: "com.google.android.apps.messaging"),
                        "timestamp" to System.currentTimeMillis()
                    )
                    dispatchSmsEvent(eventData)
                    result.success(true)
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
