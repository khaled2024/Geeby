package com.geeby.geeby

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper

data class QueuedNotification(
    val id: Long,
    val packageName: String,
    val title: String,
    val text: String,
    val timestampMs: Long
)

class NotificationQueueDb(context: Context) :
    SQLiteOpenHelper(context, "geeby_native_queue.db", null, 1) {

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE pending_notifications (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                package_name TEXT NOT NULL,
                title TEXT NOT NULL,
                text TEXT NOT NULL,
                timestamp_ms INTEGER NOT NULL
            )
            """.trimIndent()
        )
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        // Initial version
    }

    fun enqueue(packageName: String, title: String, text: String, timestampMs: Long) {
        val values = ContentValues().apply {
            put("package_name", packageName)
            put("title", title)
            put("text", text)
            put("timestamp_ms", timestampMs)
        }
        writableDatabase.insert("pending_notifications", null, values)
    }

    fun drainAll(): List<Map<String, Any>> {
        val results = mutableListOf<Map<String, Any>>()
        val db = writableDatabase
        db.beginTransaction()
        try {
            val cursor = db.rawQuery(
                "SELECT id, package_name, title, text, timestamp_ms FROM pending_notifications ORDER BY timestamp_ms ASC",
                null
            )
            cursor.use {
                while (it.moveToNext()) {
                    results.add(
                        mapOf(
                            "packageName" to it.getString(1),
                            "title" to it.getString(2),
                            "text" to it.getString(3),
                            "timestampMs" to it.getLong(4)
                        )
                    )
                }
            }
            db.delete("pending_notifications", null, null)
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
        return results
    }
}
