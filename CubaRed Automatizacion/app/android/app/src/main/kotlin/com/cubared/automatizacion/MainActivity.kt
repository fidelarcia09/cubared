package com.cubared.automatizacion

import android.content.Intent
import android.provider.Settings
import android.text.TextUtils
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "cubared/transfer_capture"
    private lateinit var queue: TransferEventDatabase

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        queue = TransferEventDatabase(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceId" -> result.success(queue.deviceId())
                "getPendingEvents" -> result.success(queue.pendingEvents())
                "ackEvents" -> {
                    queue.acknowledge(call.argument<List<Int>>("localIds") ?: emptyList())
                    result.success(true)
                }
                "isNotificationAccessEnabled" -> result.success(isNotificationAccessEnabled())
                "openNotificationAccessSettings" -> {
                    startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun isNotificationAccessEnabled(): Boolean {
        val expected = "$packageName/${TransferNotificationListener::class.java.name}"
        val enabled = Settings.Secure.getString(contentResolver, "enabled_notification_listeners") ?: return false
        return TextUtils.SimpleStringSplitter(':').run {
            setString(enabled)
            any { it.equals(expected, ignoreCase = true) }
        }
    }
}
