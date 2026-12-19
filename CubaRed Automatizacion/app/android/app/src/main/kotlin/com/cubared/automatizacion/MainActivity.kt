package com.cubared.automatizacion

import android.content.Intent
import android.provider.Settings
import android.text.TextUtils
import androidx.work.WorkManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "cubared/transfer_capture"
    // Open the local database only when the UI or a capture actually needs it.
    private val queue by lazy(LazyThreadSafetyMode.SYNCHRONIZED) { TransferEventDatabase(applicationContext) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "initializeBackgroundSync" -> {
                        try {
                            TransferSyncWorker.schedulePeriodic(applicationContext)
                            result.success(true)
                        } catch (error: Exception) {
                            android.util.Log.e("CubaRedAutomation", "Unable to initialize background sync", error)
                            result.error("BACKGROUND_SYNC_INIT_FAILED", error.message ?: "Background sync unavailable", null)
                        }
                    }
                    "getDeviceId" -> result.success(queue.deviceId())
                    "getPendingEvents" -> result.success(queue.pendingEvents())
                    "ackEvents" -> { queue.acknowledge(call.argument<List<Int>>("localIds") ?: emptyList()); result.success(true) }
                    "saveAuthTokens" -> {
                        val access = call.argument<String>("accessToken")
                        val refresh = call.argument<String>("refreshToken")
                        if (access.isNullOrBlank() || refresh.isNullOrBlank()) result.error("INVALID_SESSION", "Missing session tokens", null)
                        else {
                            BackgroundAuthStore.save(applicationContext, access, refresh)
                            try { TransferSyncWorker.enqueueImmediate(applicationContext) }
                            catch (error: Exception) { android.util.Log.e("CubaRedAutomation", "Unable to enqueue sync", error) }
                            result.success(true)
                        }
                    }
                    "clearAuthTokens" -> {
                        BackgroundAuthStore.clear(applicationContext)
                        try { WorkManager.getInstance(applicationContext).cancelUniqueWork("cubared-transfer-sync-now") }
                        catch (error: Exception) { android.util.Log.e("CubaRedAutomation", "Unable to cancel sync", error) }
                        result.success(true)
                    }
                    "isNotificationAccessEnabled" -> result.success(isNotificationAccessEnabled())
                    "openNotificationAccessSettings" -> { startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)); result.success(true) }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                android.util.Log.e("CubaRedAutomation", "Method channel failure: ${call.method}", error)
                result.error("NATIVE_OPERATION_FAILED", error.message ?: "Native operation failed", null)
            }
        }
    }

    private fun isNotificationAccessEnabled(): Boolean {
        val expected = "$packageName/${TransferNotificationListener::class.java.name}"
        val enabled = Settings.Secure.getString(contentResolver, "enabled_notification_listeners") ?: return false
        return TextUtils.SimpleStringSplitter(':').run { setString(enabled); any { it.equals(expected, ignoreCase = true) } }
    }
}
