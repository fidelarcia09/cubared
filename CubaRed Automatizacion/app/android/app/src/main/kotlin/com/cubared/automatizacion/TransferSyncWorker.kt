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
        var access = BackgroundAuthStore.accessToken(applicationContext) ?: return Result.success()
        var refresh = BackgroundAuthStore.refreshToken(applicationContext) ?: return Result.success()

        // Drain the durable local queue in 50-event batches. Never delete a row
        // unless the server confirms receipt or reports it as an already-seen duplicate.
        while (true) {
            val events = queue.pendingEvents()
            if (events.isEmpty()) return Result.success()

            var response = try {
                postEvents(access, queue.deviceId(), events)
            } catch (_: Exception) {
                return Result.retry()
            }
            if (response.first == 401) {
                val refreshed = refreshSession(refresh) ?: return Result.retry()
                access = refreshed.first
                refresh = refreshed.second
                BackgroundAuthStore.updateTokens(applicationContext, access, refresh)
                response = try {
                    postEvents(access, queue.deviceId(), events)
                } catch (_: Exception) {
                    return Result.retry()
                }
            }

            val (code, body) = response
            if (code !in 200..299) {
                return if (code in 400..499 && code != 429) Result.failure() else Result.retry()
            }

            val (acknowledged, retryIds) = try {
                val results = JSONObject(body).optJSONArray("results") ?: return Result.retry()
                val ids = mutableListOf<Int>()
                val retryIds = mutableListOf<Int>()
                for (i in events.indices) {
                    val localId = (events[i]["localId"] as Number).toInt()
                    val status = if (i < results.length()) results.optJSONObject(i)?.optString("status").orEmpty() else "RETRY"
                    if (status in setOf("PENDING", "MATCHED", "AMBIGUOUS", "QUEUED", "DUPLICATE", "RECIPIENT_MISMATCH", "INVALID_OR_IGNORED")) ids += localId else retryIds += localId
                }
                if (retryIds.isNotEmpty()) queue.markForRetry(retryIds)
                ids to retryIds
            } catch (_: Exception) {
                return Result.retry()
            }

            if (acknowledged.isNotEmpty()) queue.acknowledge(acknowledged)
            if (retryIds.isNotEmpty() || acknowledged.size != events.size) return Result.retry()
        }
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
