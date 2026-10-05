package com.example.titan_sheild

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Lightweight Boot Completed Receiver for TitanShield.
 * Strictly conforms to Part 16:
 * - Restores lightweight background state
 * - Schedules any pending offline work via WorkManager if needed
 * - Avoids illegal/restricted foreground service launches from boot
 * - Triggers NotificationListener re-evaluation
 */
class TitanShieldBootReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "TitanShieldBootReceiver"
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED || action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            Log.i(TAG, "Device boot completed or package replaced: $action. Verifying background protection state.")

            val isGranted = TitanShieldNotificationListener.isNotificationAccessGranted(context)
            Log.i(TAG, "Notification listener access granted on boot: $isGranted")

            if (isGranted) {
                // If there are pending scans in the offline queue, schedule WorkManager to process them
                TitanShieldBackgroundScanner.scheduleWorkManagerRetry(context)
            }
        }
    }
}
