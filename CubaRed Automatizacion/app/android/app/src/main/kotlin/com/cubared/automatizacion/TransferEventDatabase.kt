package com.cubared.automatizacion

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import java.util.UUID

class TransferEventDatabase(context: Context) : SQLiteOpenHelper(context, "cubared_transfer_queue.db", null, 2) {
    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL("""CREATE TABLE transfer_events (
            local_id INTEGER PRIMARY KEY AUTOINCREMENT,
            local_event_key TEXT NOT NULL UNIQUE,
            capture_package TEXT NOT NULL,
            method TEXT NOT NULL,
            amount_minor_units INTEGER NOT NULL,
            sender_phone TEXT NOT NULL,
            recipient_account TEXT NOT NULL,
            transaction_reference TEXT NOT NULL UNIQUE,
            raw_date TEXT NOT NULL,
            received_at_millis INTEGER NOT NULL,
            attempt_count INTEGER NOT NULL DEFAULT 0,
            last_attempt_at_millis INTEGER NOT NULL DEFAULT 0
        )""")
        db.execSQL("CREATE INDEX idx_transfer_events_retry_order ON transfer_events(last_attempt_at_millis, local_id)")
        db.execSQL("CREATE TABLE metadata (key TEXT PRIMARY KEY, value TEXT NOT NULL)")
        db.insert("metadata", null, ContentValues().apply {
            put("key", "device_id")
            put("value", UUID.randomUUID().toString())
        })
    }
    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        if (oldVersion < 2) {
            db.execSQL("ALTER TABLE transfer_events ADD COLUMN attempt_count INTEGER NOT NULL DEFAULT 0")
            db.execSQL("ALTER TABLE transfer_events ADD COLUMN last_attempt_at_millis INTEGER NOT NULL DEFAULT 0")
            db.execSQL("CREATE INDEX IF NOT EXISTS idx_transfer_events_retry_order ON transfer_events(last_attempt_at_millis, local_id)")
        }
    }

    @Synchronized
    fun deviceId(): String {
        readableDatabase.rawQuery("SELECT value FROM metadata WHERE key='device_id'", null).use {
            if (it.moveToFirst()) return it.getString(0)
        }
        val id = UUID.randomUUID().toString()
        writableDatabase.insertOrThrow("metadata", null, ContentValues().apply {
            put("key", "device_id")
            put("value", id)
        })
        return id
    }

    @Synchronized
    fun insert(event: TransferEvent): Boolean {
        val values = ContentValues().apply {
            put("local_event_key", event.localEventKey)
            put("capture_package", event.capturePackage)
            put("method", event.method)
            put("amount_minor_units", event.amountMinorUnits)
            put("sender_phone", event.senderPhone)
            put("recipient_account", event.recipientAccount)
            put("transaction_reference", event.transactionReference)
            put("raw_date", event.rawDate)
            put("received_at_millis", event.receivedAtMillis)
        }
        val inserted = writableDatabase.insertWithOnConflict("transfer_events", null, values, SQLiteDatabase.CONFLICT_IGNORE)
        return inserted != -1L
    }

    @Synchronized
    fun pendingEvents(): List<Map<String, Any>> {
        val rows = mutableListOf<Map<String, Any>>()
        readableDatabase.rawQuery(
            """SELECT local_id, local_event_key, capture_package, method, amount_minor_units,
               sender_phone, recipient_account, transaction_reference, raw_date, received_at_millis
               FROM transfer_events ORDER BY last_attempt_at_millis ASC, local_id ASC LIMIT 50""", null
        ).use { c ->
            while (c.moveToNext()) rows += mapOf(
                "localId" to c.getInt(0), "localEventKey" to c.getString(1),
                "capturePackage" to c.getString(2), "method" to c.getString(3),
                "amountMinorUnits" to c.getLong(4), "senderPhone" to c.getString(5),
                "recipientAccount" to c.getString(6), "transactionReference" to c.getString(7),
                "rawDate" to c.getString(8), "receivedAtMillis" to c.getLong(9)
            )
        }
        return rows
    }

    @Synchronized
    fun markForRetry(ids: List<Int>) {
        if (ids.isEmpty()) return
        val now = System.currentTimeMillis()
        writableDatabase.beginTransaction()
        try {
            ids.forEach { id ->
                writableDatabase.execSQL(
                    "UPDATE transfer_events SET attempt_count=attempt_count+1, last_attempt_at_millis=? WHERE local_id=?",
                    arrayOf<Any>(now, id)
                )
            }
            writableDatabase.setTransactionSuccessful()
        } finally { writableDatabase.endTransaction() }
    }

    @Synchronized
    fun acknowledge(ids: List<Int>) {
        if (ids.isEmpty()) return
        writableDatabase.beginTransaction()
        try {
            ids.forEach { writableDatabase.delete("transfer_events", "local_id=?", arrayOf(it.toString())) }
            writableDatabase.setTransactionSuccessful()
        } finally { writableDatabase.endTransaction() }
    }
}
