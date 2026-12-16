package com.cubared.automatizacion

import android.os.Bundle
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class TransferNotificationListener : NotificationListenerService() {
    private lateinit var queue: TransferEventDatabase

    override fun onCreate() {
        super.onCreate()
        queue = TransferEventDatabase(this)
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        if (sbn.packageName != "com.google.android.apps.messaging") return
        val extras: Bundle = sbn.notification.extras ?: return
        val title = extras.getCharSequence("android.title")?.toString().orEmpty()
        val body = extras.getCharSequence("android.bigText")?.toString()
            ?.takeIf { it.isNotBlank() }
            ?: extras.getCharSequence("android.text")?.toString().orEmpty()
        val event = PagoMovilParser.parse("$title\n$body") ?: return
        if (queue.insert(event)) TransferSyncWorker.enqueueImmediate(applicationContext)
    }
}
