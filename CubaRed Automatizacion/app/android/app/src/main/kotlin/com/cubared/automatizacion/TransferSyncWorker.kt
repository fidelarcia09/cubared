package com.cubared.automatizacion

import android.content.Context
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

class TransferSyncWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        val queue = TransferEventDatabase(applicationContext)
        val events = queue.pendingEvents()
        if (events.isEmpty()) return Result.success()

        var access = BackgroundAuthStore.accessToken(applicationContext) ?: return Result.retry()
        val refresh = BackgroundAuthStore.refreshToken(applicationContext) ?: return Result.retry()
        var response = postEvents(access, queue.deviceId(), events)
        if (response.first == 401) {
            val refreshed = refreshSession(refresh) ?: return Result.retry()
            access = refreshed.first
            BackgroundAuthStore.updateTokens(applicationContext, refreshed.first, refreshed.second)
            response = postEvents(access, queue.deviceId(), events)
        }
        val (code, body) = response
        if (code !in 200..299) return if (code in 400..499 && code != 429) Result.failure() else Result.retry()

        return try {
            val results = JSONObject(body).optJSONArray("results") ?: return Result.retry()
            val acknowledged = mutableListOf<Int>()
            for (i in 0 until minOf(results.length(), events.size)) {
                val status = results.optJSONObject(i)?.optString("status").orEmpty()
                if (status != "RETRY") acknowledged += (events[i]["localId"] as Number).toInt()
            }
            if (acknowledged.isNotEmpty()) queue.acknowledge(acknowledged)
            if (acknowledged.size == events.size) {
                if (queue.pendingEvents().isNotEmpty()) enqueueImmediate(applicationContext)
                Result.success()
            } else Result.retry()
        } catch (_: Exception) { Result.retry() }
    }

    private fun postEvents(token: String, deviceId: String, rows: List<Map<String, Any>>): Pair<Int, String> {
        val arr = JSONArray()
        rows.forEach { row ->
            arr.put(JSONObject().apply {
                put("localEventKey", row["localEventKey"])
                put("capturePackage", row["capturePackage"])
                put("method", row["method"])
                put("amountMinorUnits", row["amountMinorUnits"])
                put("senderPhone", row["senderPhone"])
                put("recipientAccount", row["recipientAccount"])
                put("transactionReference", row["transactionReference"])
                put("rawDate", row["rawDate"])
                put("receivedAtMillis", row["receivedAtMillis"])
            })
        }
        val payload = JSONObject().put("deviceId", deviceId).put("events", arr).toString()
        return request(
            URL("${BuildConfig.SUPABASE_URL}/functions/v1/cubared-transfer-sync"),
            "POST", token, payload
        )
    }

    private fun refreshSession(refreshToken: String): Pair<String, String>? {
        return try {
            val payload = JSONObject().put("refresh_token", refreshToken).toString()
            val (code, body) = request(
                URL("${BuildConfig.SUPABASE_URL}/auth/v1/token?grant_type=refresh_token"),
                "POST", null, payload
            )
            if (code !in 200..299) return null
            val obj = JSONObject(body)
            val access = obj.optString("access_token")
            val refresh = obj.optString("refresh_token", refreshToken)
            if (access.isBlank() || refresh.isBlank()) null else access to refresh
        } catch (_: Exception) { null }
    }

    private fun request(url: URL, method: String, bearer: String?, body: String): Pair<Int, String> {
        val connection = (url.openConnection() as HttpURLConnection).apply {
            requestMethod = method
            connectTimeout = 15000
            readTimeout = 20000
            doOutput = true
            setRequestProperty("Content-Type", "application/json")
            setRequestProperty("apikey", BuildConfig.SUPABASE_ANON_KEY)
            if (bearer != null) setRequestProperty("Authorization", "Bearer $bearer")
        }
        return try {
            connection.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
            val code = connection.responseCode
            val stream = if (code in 200..299) connection.inputStream else connection.errorStream
            val response = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            code to response
        } finally { connection.disconnect() }
    }

    companion object {
        fun enqueueImmediate(context: Context) {
            val request = androidx.work.OneTimeWorkRequestBuilder<TransferSyncWorker>()
                .setConstraints(androidx.work.Constraints.Builder()
                    .setRequiredNetworkType(androidx.work.NetworkType.CONNECTED).build())
                .setBackoffCriteria(androidx.work.BackoffPolicy.EXPONENTIAL, 30L, java.util.concurrent.TimeUnit.SECONDS)
                .build()
            androidx.work.WorkManager.getInstance(context).enqueueUniqueWork(
                "cubared-transfer-sync-now", androidx.work.ExistingWorkPolicy.KEEP, request
            )
        }
        fun schedulePeriodic(context: Context) {
            val request = androidx.work.PeriodicWorkRequestBuilder<TransferSyncWorker>(15, java.util.concurrent.TimeUnit.MINUTES)
                .setConstraints(androidx.work.Constraints.Builder()
                    .setRequiredNetworkType(androidx.work.NetworkType.CONNECTED).build())
                .build()
            androidx.work.WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                "cubared-transfer-sync-periodic", androidx.work.ExistingPeriodicWorkPolicy.KEEP, request
            )
        }
    }
}
