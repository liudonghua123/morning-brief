package com.morningbrief.morning_brief

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName = "morning_brief/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isIgnoringBatteryOptimizations" -> result.success(
                    HomeWifiService.isIgnoringBatteryOptimizations(this),
                )

                "requestIgnoreBatteryOptimizations" -> result.success(
                    HomeWifiService.requestIgnoreBatteryOptimizations(this),
                )

                "startWifiMonitor" -> {
                    val ssid = call.argument<String>("homeSsid") ?: ""
                    val vibrate = call.argument<Boolean>("vibrate") ?: true
                    if (ssid.isBlank()) {
                        result.error("invalid", "homeSsid is empty", null)
                    } else {
                        try {
                            HomeWifiService.start(this, ssid, vibrate)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("error", e.message, null)
                        }
                    }
                }

                "stopWifiMonitor" -> {
                    HomeWifiService.stop(this)
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }
}
