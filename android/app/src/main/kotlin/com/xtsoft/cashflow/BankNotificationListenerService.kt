package com.xtsoft.cashflow

import android.app.Notification
import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import android.content.ComponentName
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import java.security.MessageDigest
import java.util.concurrent.Executors

class BankNotificationListenerService : NotificationListenerService() {
    companion object {
        private const val PREFS_NAME = "cashflow_bg_notis"
        private const val KEY_QUEUE = "pending_json"
        private const val ENABLED = "enabled"
        private const val PACKAGE_MAP = "packages"
        private const val BUILTIN_PACKAGES = "builtin_packages"

        private val queueWorker = Executors.newSingleThreadExecutor()
        private var queueDatabase: Queue? = null
        private var legacyChecked = false

        @Volatile
        var listenerConnected = false
            private set

        // All calls into Queue and legacy migration are serialized here.
        fun <T> onQueueThread(operation: () -> T, complete: (Result<T>) -> Unit) {
            queueWorker.execute { complete(runCatching(operation)) }
        }

        private fun queue(context: Context): Queue = queueDatabase ?: Queue(
            context.applicationContext,
        ).also { queueDatabase = it }

        @Volatile
        var onNotificationReceived: ((Map<String, Any>) -> Unit)? = null

        private fun settings(context: Context) =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        fun captureEnabled(context: Context): Boolean =
            settings(context).getBoolean(ENABLED, true)

        fun linkedPackages(context: Context): String =
            settings(context).getString(PACKAGE_MAP, "{}") ?: "{}"

        fun saveConfiguration(context: Context, enabled: Boolean, packages: String, knownPackages: Set<String>) {
            settings(context).edit().putBoolean(ENABLED, enabled)
                .putString(PACKAGE_MAP, packages).putStringSet(BUILTIN_PACKAGES, knownPackages).apply()
        }

        private fun makePayload(
            key: String, pkg: String, title: String, body: String, time: Long,
        ): Map<String, Any> {
            val envelope = JSONArray(listOf(key, pkg, time, title, body)).toString()
            val id = MessageDigest.getInstance("SHA-256").digest(envelope.toByteArray())
                .joinToString("") { "%02x".format(it) }
            return mapOf("eventId" to id, "packageName" to pkg,
                "title" to title, "body" to body, "receivedAtMs" to time)
        }

        private fun Queue.insert(payload: Map<String, Any>): Boolean {
            val values = ContentValues().apply {
                put("id", payload["eventId"] as String)
                put("pkg", payload["packageName"] as String)
                put("title", payload["title"] as String)
                put("body", payload["body"] as String)
                put("time", payload["receivedAtMs"] as Long)
            }
            return writableDatabase.insertWithOnConflict(
                "events", null, values, SQLiteDatabase.CONFLICT_IGNORE,
            ) != -1L
        }

        private fun migrateLegacyQueue(context: Context, queue: Queue) {
            if (legacyChecked) return
            val prefs = settings(context)
            val raw = prefs.getString(KEY_QUEUE, null)
            if (raw == null) {
                legacyChecked = true
                return
            }
            runCatching {
                val items = JSONArray(raw)
                for (index in 0 until items.length()) {
                    val item = items.optJSONObject(index) ?: continue
                    val pkg = item.optString("packageName")
                    if (!isConfiguredPackage(context, pkg)) continue
                    queue.insert(makePayload("", pkg, item.optString("title"), item.optString("body"),
                        item.optLong("receivedAtMs")))
                }
            }.onSuccess {
                prefs.edit().remove(KEY_QUEUE).apply()
                legacyChecked = true
            }
        }

        fun pendingPage(
            context: Context, afterTime: Long?, afterId: String?, limit: Int,
        ): List<Map<String, Any>> {
            val queue = queue(context)
            migrateLegacyQueue(context, queue)
            val paged = afterTime != null && afterId != null
            val where = if (paged) "time > ? OR (time = ? AND id > ?)" else null
            val args = if (paged) arrayOf(afterTime.toString(), afterTime.toString(), afterId!!) else null
            return queue.readableDatabase.query(
                "events", null, where, args, null, null, "time, id", limit.coerceIn(1, 64).toString(),
            ).use { cursor ->
                buildList {
                    while (cursor.moveToNext()) {
                        add(mapOf(
                            "eventId" to cursor.getString(0),
                            "packageName" to cursor.getString(1),
                            "title" to cursor.getString(2),
                            "body" to cursor.getString(3),
                            "receivedAtMs" to cursor.getLong(4),
                        ))
                    }
                }
            }
        }

        fun acknowledge(context: Context, ids: List<String>) {
            if (ids.isEmpty()) return
            val db = queue(context).writableDatabase
            db.beginTransaction()
            try {
                for (page in ids.chunked(64)) {
                    val placeholders = page.joinToString(",") { "?" }
                    db.delete("events", "id IN ($placeholders)", page.toTypedArray())
                }
                db.setTransactionSuccessful()
            } finally {
                db.endTransaction()
            }
        }

        private fun isConfiguredPackage(context: Context, pkg: String): Boolean =
            pkg in knownBankPrefixes ||
                settings(context).getStringSet(BUILTIN_PACKAGES, emptySet()).orEmpty().contains(pkg) ||
                runCatching {
                org.json.JSONObject(linkedPackages(context)).has(pkg)
            }.getOrDefault(false)

        private class Queue(context: Context) : SQLiteOpenHelper(
            context, "cashflow_notification_queue.db", null, 1,
        ) {
            override fun onCreate(db: SQLiteDatabase) {
                db.execSQL(
                    "CREATE TABLE events (id TEXT PRIMARY KEY, pkg TEXT NOT NULL, " +
                        "title TEXT NOT NULL, body TEXT NOT NULL, time INTEGER NOT NULL)",
                )
                db.execSQL("CREATE INDEX event_time ON events (time)")
            }
            override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) = Unit
        }

        private val gmailPreviewBank = Regex(
            "\\b(?:timo|momo|vietcombank|vcb|mbbank|mb bank|techcombank|acb|bidv|tpbank|vpbank|vietinbank|agribank|sacombank|zalopay)\\b",
            RegexOption.IGNORE_CASE,
        )
        private val otpNotice = Regex(
            "\\botp\\b|mã xác thực|ma xac thuc|verification code",
            RegexOption.IGNORE_CASE,
        )

        private val knownBankPrefixes = setOf(
            "com.VCB",
            "vn.com.techcombank.bb.app",
            "vn.com.techcombank.bb.corp.app",
            "com.mbmobile",
            "mobile.acb.com.vn",
            "com.mservice.momotransfer",
            "com.vnpay.bidv",
            "com.vietinbank.ipay",
            "com.tpb.mb.gprsandroid",
            "com.vnpay.vpbankonline",
            "com.sacombank.ewallet",
            "com.vnpay.Agribank3g",
            "com.vib.myvib2",
            "vn.com.vng.zalopay",
            "io.timo.vn",
            "io.lifestyle.plus",
            "xyz.be.cake",
            "vn.com.msb.smartBanking",
            "vn.com.ocb.awe",
            "com.vnpay.hdbank",
            "vn.shb.saha.mbanking",
            "com.google.android.gm",
            "vn.com.lpb.lienviet24h", "vn.com.seabank.mb1", "com.vnpay.SCB",
            "ops.namabank.com.vn", "com.vnpay.EximBankOmni",
            "vn.com.techcombank.mb.android", "com.acb.mobile",
        )
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val reconnect = Runnable {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
            !listenerConnected && captureEnabled(applicationContext)) {
            runCatching {
                requestRebind(ComponentName(this, BankNotificationListenerService::class.java))
            }
        }
    }

    override fun onListenerConnected() {
        listenerConnected = true
        mainHandler.removeCallbacks(reconnect)
    }

    override fun onListenerDisconnected() {
        listenerConnected = false
        mainHandler.postDelayed(reconnect, 2_000)
    }

    override fun onDestroy() {
        mainHandler.removeCallbacks(reconnect)
        listenerConnected = false
        super.onDestroy()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val pkg = sbn.packageName ?: return
        if (pkg == applicationContext.packageName || !captureEnabled(applicationContext)) return
        val notification = sbn.notification ?: return
        if ((notification.flags and Notification.FLAG_GROUP_SUMMARY) != 0) return

        val extras = notification.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim()
        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()?.trim()
        val textLines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
            ?.mapNotNull { it?.toString()?.trim() }
            ?.filter { it.isNotEmpty() }
            ?.joinToString(" ")
        val body = listOfNotNull(
            bigText?.takeIf { it.isNotEmpty() },
            text?.takeIf { it.isNotEmpty() },
            textLines?.takeIf { it.isNotEmpty() },
            subText?.takeIf { it.isNotEmpty() },
        ).firstOrNull().orEmpty()
        if (title.isEmpty() && body.isEmpty()) return

        val preview = "$title $body"
        if (otpNotice.containsMatchIn(preview)) return
        // Only bank-related Gmail previews belong in a durable banking queue.
        if (pkg == "com.google.android.gm" &&
            (!gmailPreviewBank.containsMatchIn(preview) || !preview.any(Char::isDigit))) return

        val receivedAtMs = if (sbn.postTime > 0) sbn.postTime else System.currentTimeMillis()
        val key = sbn.key
        val app = applicationContext
        val configured = isConfiguredPackage(app, pkg)
        if (!configured && onNotificationReceived == null) return
        queueWorker.execute {
            if (!captureEnabled(app)) return@execute
            val payload = makePayload(key, pkg, title.take(512), body.take(4096), receivedAtMs)
            if (!configured) {
                // Discovery is available in the live UI and never persisted by native code.
                onNotificationReceived?.invoke(payload - "eventId")
                return@execute
            }
            val inserted = runCatching { queue(app).insert(payload) }.getOrDefault(false)
            if (inserted) onNotificationReceived?.invoke(payload)
        }
    }
}
