package com.morningbrief.morning_brief

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Restarts the home Wi-Fi monitor after a reboot when it was configured.
 *
 * The service persists its own configuration (home SSID) in
 * [HomeWifiService.PREFS_NAME]; the Dart side passes the SSID again when it
 * starts the service explicitly, so an empty extra here is fine.
 */
class BootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        if (!HomeWifiService.isConfigured(context)) return
        try {
            val prefs = context.getSharedPreferences(
                HomeWifiService.PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            HomeWifiService.start(
                context,
                homeSsid = prefs.getString(HomeWifiService.KEY_HOME_SSID, "") ?: "",
                vibrate = prefs.getBoolean(HomeWifiService.KEY_VIBRATE, true),
            )
        } catch (_: Exception) {
            // Starting a service from the boot receiver can fail on some ROMs;
            // the app restarts monitoring next time it runs.
        }
    }
}
