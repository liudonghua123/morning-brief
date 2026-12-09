package com.morningbrief.morning_brief

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import android.net.wifi.WifiManager

/**
 * Foreground service that keeps the home Wi-Fi departure reminder alive even
 * when the app process is killed.
 *
 * It combines a Wi-Fi transport network callback with a 30-second SSID poll,
 * so both "Wi-Fi turned off" and "roamed to a different network" transitions
 * are detected. State lives in a private prefs file so [BootReceiver] can
 * restart monitoring after a reboot.
 */
class HomeWifiService : Service() {

    private val handler = Handler(Looper.getMainLooper())
    private var connectivityManager: ConnectivityManager? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    private val prefs by lazy {
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    }

    private val pollRunnable = object : Runnable {
        override fun run() {
            evaluate()
            handler.postDelayed(this, POLL_INTERVAL_MS)
        }
    }

    override fun onCreate() {
        super.onCreate()
        createChannels()
        startInForeground()
        registerNetworkCallback()
        handler.post(pollRunnable)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val ssid = intent?.getStringExtra(EXTRA_HOME_SSID)
        if (!ssid.isNullOrBlank()) {
            prefs.edit()
                .putString(KEY_HOME_SSID, ssid)
                .putBoolean(KEY_VIBRATE, intent.getBooleanExtra(EXTRA_VIBRATE, true))
                .apply()
        }
        if (prefs.getString(KEY_HOME_SSID, null).isNullOrBlank()) {
            stopSelf()
            return START_NOT_STICKY
        }
        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(pollRunnable)
        networkCallback?.let { connectivityManager?.unregisterNetworkCallback(it) }
        networkCallback = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    // --- monitoring ---------------------------------------------------------

    private fun registerNetworkCallback() {
        connectivityManager =
            getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val request = NetworkRequest.Builder()
            .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
            .build()
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) = evaluate()
            override fun onLost(network: Network) = evaluate()
        }
        networkCallback = callback
        try {
            connectivityManager?.registerNetworkCallback(request, callback)
        } catch (_: Exception) {
            // Polling alone still works.
        }
    }

    /**
     * Compare the current network against the stored home SSID.
     *
     * When the SSID is unreadable (location permission revoked, location
     * services off) the state is left untouched so no false reminder fires.
     */
    private fun evaluate() {
        val home = prefs.getString(KEY_HOME_SSID, null) ?: return
        val wasHome = prefs.getBoolean(KEY_WAS_HOME, false)

        val wifiManager =
            applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
        val info = try {
            wifiManager.connectionInfo
        } catch (_: SecurityException) {
            null
        }

        // Not associated with any Wi-Fi network at all.
        if (info == null || info.networkId == -1) {
            if (wasHome) markLeft()
            return
        }

        val ssid = info.ssid?.removeSurrounding("\"")?.trim()
        if (ssid.isNullOrBlank() || ssid.equals("<unknown ssid>", ignoreCase = true)) {
            // Cannot tell which network we are on; avoid guessing.
            return
        }

        if (ssid == home) {
            if (!wasHome) prefs.edit().putBoolean(KEY_WAS_HOME, true).apply()
        } else if (wasHome) {
            markLeft()
        }
    }

    private fun markLeft() {
        prefs.edit().putBoolean(KEY_WAS_HOME, false).apply()
        notifyLeave()
    }

    // --- notifications ------------------------------------------------------

    private fun createChannels() {
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL_MONITOR,
                getString(R.string.wifi_monitor_channel),
                NotificationManager.IMPORTANCE_MIN,
            ),
        )
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL_LEAVE,
                getString(R.string.wifi_leave_channel),
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                enableVibration(prefs.getBoolean(KEY_VIBRATE, true))
            },
        )
    }

    private fun startInForeground() {
        val notification = monitorNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ServiceCompat.startForeground(
                this,
                NOTIFICATION_ID_MONITOR,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
        } else {
            startForeground(NOTIFICATION_ID_MONITOR, notification)
        }
    }

    private fun monitorNotification(): Notification {
        val tapIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, CHANNEL_MONITOR)
            .setSmallIcon(android.R.drawable.stat_sys_download_done)
            .setContentTitle(getString(R.string.wifi_monitor_title))
            .setContentText(getString(R.string.wifi_monitor_text))
            .setOngoing(true)
            .setContentIntent(tapIntent)
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .build()
    }

    private fun notifyLeave() {
        val manager = getSystemService(NotificationManager::class.java)
        val tapIntent = PendingIntent.getActivity(
            this,
            1,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(this, CHANNEL_LEAVE)
            .setSmallIcon(android.R.drawable.stat_notify_error)
            .setContentTitle(getString(R.string.wifi_leave_title))
            .setContentText(getString(R.string.wifi_leave_text))
            .setAutoCancel(true)
            .setContentIntent(tapIntent)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVibrate(
                if (prefs.getBoolean(KEY_VIBRATE, true)) longArrayOf(0, 400, 200, 400)
                else longArrayOf(0, 0),
            )
            .build()
        try {
            manager.notify(NOTIFICATION_ID_LEAVE, notification)
        } catch (_: SecurityException) {
            // Notification permission revoked; nothing we can do here.
        }
    }

    companion object {
        const val PREFS_NAME = "mb_wifi_monitor"
        const val KEY_HOME_SSID = "home_ssid"
        const val KEY_WAS_HOME = "was_home"
        const val KEY_VIBRATE = "vibrate"
        const val EXTRA_HOME_SSID = "home_ssid"
        const val EXTRA_VIBRATE = "vibrate"
        const val CHANNEL_MONITOR = "wifi_monitor"
        const val CHANNEL_LEAVE = "leave_home"
        const val NOTIFICATION_ID_MONITOR = 2001
        const val NOTIFICATION_ID_LEAVE = 2002
        const val POLL_INTERVAL_MS = 30_000L

        fun start(context: Context, homeSsid: String, vibrate: Boolean) {
            val intent = Intent(context, HomeWifiService::class.java)
                .putExtra(EXTRA_HOME_SSID, homeSsid)
                .putExtra(EXTRA_VIBRATE, vibrate)
            context.startForegroundService(intent)
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, HomeWifiService::class.java))
        }

        fun isConfigured(context: Context): Boolean {
            return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getString(KEY_HOME_SSID, null)
                .isNullOrBlank()
                .not()
        }

        fun isIgnoringBatteryOptimizations(context: Context): Boolean {
            val pm = context.getSystemService(Context.POWER_SERVICE)
                as android.os.PowerManager
            return pm.isIgnoringBatteryOptimizations(context.packageName)
        }

        fun requestIgnoreBatteryOptimizations(context: Context): Boolean {
            return try {
                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                    .setData(android.net.Uri.parse("package:${context.packageName}"))
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
                true
            } catch (_: Exception) {
                false
            }
        }
    }
}
