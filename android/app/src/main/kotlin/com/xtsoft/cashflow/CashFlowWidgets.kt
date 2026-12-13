package com.xtsoft.cashflow

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.text.NumberFormat
import java.util.Locale

object CashFlowWidgetUpdater {
    private const val PREFS_NAME = "cashflow_home_widgets"
    private const val KEY_SNAPSHOT_JSON = "snapshot_json"

    fun saveAndRefresh(context: Context, payload: Map<String, Any?>) {
        val json = JSONObject().apply {
            put("todayExpense", (payload["todayExpense"] as? Number)?.toLong() ?: 0L)
            put("todayIncome", (payload["todayIncome"] as? Number)?.toLong() ?: 0L)
            put("todayCount", (payload["todayCount"] as? Number)?.toInt() ?: 0)
            put("monthExpense", (payload["monthExpense"] as? Number)?.toLong() ?: 0L)
            put("monthIncome", (payload["monthIncome"] as? Number)?.toLong() ?: 0L)
            put("monthNet", (payload["monthNet"] as? Number)?.toLong() ?: 0L)
            put("updatedAtLabel", payload["updatedAtLabel"]?.toString().orEmpty())

            val budgetLimit = (payload["monthlyBudgetLimit"] as? Number)?.toLong()
            if (budgetLimit != null) put("monthlyBudgetLimit", budgetLimit)
            val budgetRemaining = (payload["monthlyBudgetRemaining"] as? Number)?.toLong()
            if (budgetRemaining != null) put("monthlyBudgetRemaining", budgetRemaining)

            val recentArray = JSONArray()
            val rawRecent = payload["recentEntries"] as? List<*>
            rawRecent?.forEach { item ->
                val map = item as? Map<*, *> ?: return@forEach
                recentArray.put(JSONObject().apply {
                    put("id", map["id"]?.toString().orEmpty())
                    put("title", map["title"]?.toString().orEmpty())
                    put("amount", (map["amount"] as? Number)?.toLong() ?: 0L)
                    put("isIncome", map["isIncome"] as? Boolean ?: false)
                    put("isPending", map["isPending"] as? Boolean ?: false)
                    put("walletName", map["walletName"]?.toString().orEmpty())
                    put("timeLabel", map["timeLabel"]?.toString().orEmpty())
                    put("photoPath", map["photoPath"]?.toString().orEmpty())
                    put("photoCount", (map["photoCount"] as? Number)?.toInt() ?: 0)
                    val pathsJson = JSONArray()
                    (map["photoPaths"] as? List<*>)?.forEach { p ->
                        val s = p?.toString()?.trim()
                        if (!s.isNullOrEmpty()) pathsJson.put(s)
                    }
                    put("photoPaths", pathsJson)
                })
            }
            put("recentEntries", recentArray)
        }

        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_SNAPSHOT_JSON, json.toString())
            .apply()

        updateAll(context)
    }

    fun updateAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val providers = listOf(
            TodayExpenseWidgetProvider::class.java,
            QuickQrWidgetProvider::class.java,
            MonthSummaryWidgetProvider::class.java,
            BudgetProgressWidgetProvider::class.java,
            RecentTransactionsWidgetProvider::class.java,
            QuickActionsWidgetProvider::class.java,
        )
        for (provider in providers) {
            val ids = manager.getAppWidgetIds(ComponentName(context, provider))
            if (ids.isNotEmpty()) {
                updateProvider(context, manager, provider, ids)
            }
        }
    }

    fun updateProvider(
        context: Context,
        manager: AppWidgetManager,
        provider: Class<out AppWidgetProvider>,
        appWidgetIds: IntArray,
    ) {
        val data = loadJson(context)
        for (appWidgetId in appWidgetIds) {
            val views = when (provider) {
                TodayExpenseWidgetProvider::class.java -> buildTodayViews(context, data, appWidgetId)
                QuickQrWidgetProvider::class.java -> buildQuickQrViews(context, appWidgetId)
                MonthSummaryWidgetProvider::class.java -> buildMonthViews(context, data, appWidgetId)
                BudgetProgressWidgetProvider::class.java -> buildBudgetViews(context, data, appWidgetId)
                RecentTransactionsWidgetProvider::class.java -> buildRecentViews(context, appWidgetId)
                QuickActionsWidgetProvider::class.java -> buildQuickActionsViews(context, appWidgetId)
                else -> continue
            }
            manager.updateAppWidget(appWidgetId, views)
        }
        if (provider == RecentTransactionsWidgetProvider::class.java && appWidgetIds.isNotEmpty()) {
            manager.notifyAppWidgetViewDataChanged(appWidgetIds, R.id.widget_recent_list)
        }
    }

    internal fun loadJson(context: Context): JSONObject {
        val raw = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_SNAPSHOT_JSON, null)
        return try {
            if (raw.isNullOrBlank()) JSONObject() else JSONObject(raw)
        } catch (_: Exception) {
            JSONObject()
        }
    }

    private fun buildTodayViews(context: Context, data: JSONObject, widgetId: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_today)
        val todayExp = data.optLong("todayExpense", 0L)
        val todayInc = data.optLong("todayIncome", 0L)
        val todayCnt = data.optInt("todayCount", 0)
        val updatedAt = data.optString("updatedAtLabel", "--:--").ifBlank { "--:--" }

        views.setTextViewText(R.id.widget_today_expense, "-${formatVnd(todayExp)}")
        views.setTextViewText(R.id.widget_today_income, "Thu: +${formatVnd(todayInc)}")
        views.setTextViewText(R.id.widget_today_count, "$todayCnt giao dịch")
        views.setTextViewText(R.id.widget_today_updated, updatedAt)
        views.setOnClickPendingIntent(
            R.id.widget_today_root,
            actionPendingIntent(context, "open_transactions", widgetId * 10 + 1),
        )
        return views
    }

    private fun buildQuickQrViews(context: Context, widgetId: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_quick_qr)
        views.setOnClickPendingIntent(
            R.id.widget_qr_root,
            actionPendingIntent(context, "open_qr", widgetId * 10 + 2),
        )
        return views
    }

    private fun buildMonthViews(context: Context, data: JSONObject, widgetId: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_month_summary)
        val monthInc = data.optLong("monthIncome", 0L)
        val monthExp = data.optLong("monthExpense", 0L)
        val monthNet = monthInc - monthExp
        val netPrefix = if (monthNet >= 0) "+" else "-"

        views.setTextViewText(R.id.widget_month_net, "$netPrefix${formatVnd(kotlin.math.abs(monthNet))}")
        views.setTextColor(
            R.id.widget_month_net,
            Color.parseColor(if (monthNet >= 0) "#059669" else "#E11D48"),
        )
        views.setTextViewText(R.id.widget_month_income, "+${formatVnd(monthInc)}")
        views.setTextViewText(R.id.widget_month_expense, "-${formatVnd(monthExp)}")

        val limit = if (data.has("monthlyBudgetLimit")) data.optLong("monthlyBudgetLimit", 0L) else 0L
        if (limit > 0L) {
            val remaining = limit - monthExp
            val rawPct = ((monthExp * 100L) / limit).toInt()
            val statusText = if (remaining >= 0) {
                "Hạn mức · Còn ${formatVnd(remaining)}"
            } else {
                "Hạn mức · Vượt ${formatVnd(kotlin.math.abs(remaining))}"
            }
            views.setTextViewText(R.id.widget_month_status_label, statusText)
            views.setTextViewText(R.id.widget_month_status_value, "$rawPct%")
            views.setTextColor(
                R.id.widget_month_status_value,
                Color.parseColor(if (remaining >= 0) "#0B8765" else "#E11D48"),
            )
            views.setProgressBar(R.id.widget_month_progress, 100, rawPct.coerceIn(0, 100), false)
        } else {
            val todayExp = data.optLong("todayExpense", 0L)
            val todayCnt = data.optInt("todayCount", 0)
            val totalFlow = monthInc + monthExp
            val incPct = if (totalFlow > 0L) ((monthInc * 100L) / totalFlow).toInt() else 0
            views.setTextViewText(
                R.id.widget_month_status_label,
                "Hôm nay: -${formatVnd(todayExp)} ($todayCnt GD)",
            )
            views.setTextViewText(
                R.id.widget_month_status_value,
                if (totalFlow > 0L) "Thu $incPct%" else "--",
            )
            views.setTextColor(R.id.widget_month_status_value, Color.parseColor("#0B8765"))
            views.setProgressBar(R.id.widget_month_progress, 100, incPct.coerceIn(0, 100), false)
        }

        views.setOnClickPendingIntent(
            R.id.widget_month_root,
            actionPendingIntent(context, "open_dashboard", widgetId * 10 + 3),
        )
        views.setOnClickPendingIntent(
            R.id.widget_month_qr_btn,
            actionPendingIntent(context, "open_qr", widgetId * 10 + 10),
        )
        views.setOnClickPendingIntent(
            R.id.widget_month_voice_btn,
            actionPendingIntent(context, "open_voice_quick", widgetId * 10 + 11),
        )
        return views
    }

    private fun buildBudgetViews(context: Context, data: JSONObject, widgetId: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_budget_progress)
        val monthExp = data.optLong("monthExpense", 0L)
        val limit = if (data.has("monthlyBudgetLimit")) data.optLong("monthlyBudgetLimit", 0L) else 0L

        if (limit > 0L) {
            val remaining = limit - monthExp
            val rawPct = ((monthExp * 100L) / limit).toInt()
            val clampedPct = rawPct.coerceIn(0, 100)
            views.setProgressBar(R.id.widget_budget_bar, 100, clampedPct, false)
            views.setTextViewText(R.id.widget_budget_percent, "$rawPct%")
            val remainingText = if (remaining >= 0) {
                "Đã chi ${formatVnd(monthExp)} · Còn ${formatVnd(remaining)}"
            } else {
                "Đã chi ${formatVnd(monthExp)} · Vượt ${formatVnd(kotlin.math.abs(remaining))}"
            }
            views.setTextViewText(R.id.widget_budget_remaining, remainingText)
            views.setTextColor(
                R.id.widget_budget_percent,
                Color.parseColor(if (remaining >= 0) "#0B8765" else "#E11D48"),
            )
        } else {
            views.setProgressBar(R.id.widget_budget_bar, 100, 0, false)
            views.setTextViewText(R.id.widget_budget_percent, "--")
            views.setTextViewText(R.id.widget_budget_remaining, "Chạm để thiết lập hạn mức tháng")
        }

        views.setOnClickPendingIntent(
            R.id.widget_budget_root,
            actionPendingIntent(context, "open_dashboard", widgetId * 10 + 4),
        )
        return views
    }

    private fun buildRecentViews(
        context: Context,
        widgetId: Int,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_recent_transactions)
        val count = loadJson(context).optJSONArray("recentEntries")?.length() ?: 0
        views.setTextViewText(
            R.id.widget_recent_header_title,
            if (count > 0) "Giao dịch gần đây ($count)" else "Giao dịch gần đây",
        )
        val serviceIntent = Intent(context, RecentTransactionsWidgetService::class.java).apply {
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
            data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
        }
        views.setRemoteAdapter(R.id.widget_recent_list, serviceIntent)
        views.setEmptyView(R.id.widget_recent_list, R.id.widget_recent_empty)
        views.setPendingIntentTemplate(
            R.id.widget_recent_list,
            actionPendingIntent(context, "open_transactions", widgetId * 10 + 5),
        )
        views.setOnClickPendingIntent(
            R.id.widget_recent_root,
            actionPendingIntent(context, "open_transactions", widgetId * 10 + 5),
        )
        views.setOnClickPendingIntent(
            R.id.widget_recent_add_btn,
            actionPendingIntent(context, "open_add", widgetId * 10 + 6),
        )
        return views
    }

    private fun buildQuickActionsViews(context: Context, widgetId: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_quick_actions)
        views.setOnClickPendingIntent(
            R.id.widget_action_add,
            actionPendingIntent(context, "open_add", widgetId * 10 + 7),
        )
        views.setOnClickPendingIntent(
            R.id.widget_action_qr,
            actionPendingIntent(context, "open_qr", widgetId * 10 + 8),
        )
        views.setOnClickPendingIntent(
            R.id.widget_action_history,
            actionPendingIntent(context, "open_transactions", widgetId * 10 + 9),
        )
        return views
    }

    private fun actionPendingIntent(context: Context, action: String, requestCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("widgetAction", action)
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    internal fun formatVnd(amount: Long): String {
        val nf = NumberFormat.getNumberInstance(Locale("vi", "VN"))
        return "${nf.format(amount)} ₫"
    }
}

class RecentTransactionsWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory =
        RecentTransactionsRemoteViewsFactory(applicationContext)
}

private class RecentTransactionsRemoteViewsFactory(
    private val context: Context,
) : RemoteViewsService.RemoteViewsFactory {
    private var items: JSONArray = JSONArray()

    override fun onCreate() {
        onDataSetChanged()
    }

    override fun onDataSetChanged() {
        items = CashFlowWidgetUpdater.loadJson(context).optJSONArray("recentEntries") ?: JSONArray()
    }

    override fun onDestroy() {
        items = JSONArray()
    }

    override fun getCount(): Int = items.length()

    override fun getViewAt(position: Int): RemoteViews? {
        if (position < 0 || position >= items.length()) return null
        val item = items.optJSONObject(position) ?: return null
        val views = RemoteViews(context.packageName, R.layout.widget_recent_item)
        val id = item.optString("id", "")
        val title = item.optString("title", "Giao dịch")
        val wallet = item.optString("walletName", "Tiền mặt")
        val time = item.optString("timeLabel", "")
        val photoPath = item.optString("photoPath", "")
        val photoPaths = item.optJSONArray("photoPaths")
        val photoCount = item.optInt("photoCount", 0)
        val amount = item.optLong("amount", 0L)
        val isIncome = item.optBoolean("isIncome", false)
        val isPending = item.optBoolean("isPending", false)

        val sign = if (isIncome) "+" else "-"
        val statusSuffix = if (isPending) " · Chờ xác nhận" else ""
        views.setTextViewText(R.id.widget_recent_item_title, title)
        views.setTextViewText(R.id.widget_recent_item_sub, "$wallet · $time$statusSuffix")
        views.setTextViewText(R.id.widget_recent_item_amt, "$sign${CashFlowWidgetUpdater.formatVnd(amount)}")
        val paths = buildList {
            if (photoPaths != null) {
                for (i in 0 until photoPaths.length()) {
                    val p = photoPaths.optString(i, "")
                    if (p.isNotBlank()) add(p)
                }
            }
            if (isEmpty() && photoPath.isNotBlank()) add(photoPath)
        }
        val thumb = loadPhotoFan(paths, maxOf(photoCount, paths.size))
        if (thumb != null) {
            views.setViewVisibility(R.id.widget_recent_item_thumb, View.VISIBLE)
            views.setImageViewBitmap(R.id.widget_recent_item_thumb, thumb)
        } else {
            views.setViewVisibility(R.id.widget_recent_item_thumb, View.GONE)
        }
        views.setTextColor(
            R.id.widget_recent_item_amt,
            Color.parseColor(
                when {
                    isPending -> "#D97706"
                    isIncome -> "#059669"
                    else -> "#E11D48"
                },
            ),
        )
        views.setOnClickFillInIntent(
            R.id.widget_recent_item_root,
            Intent().apply {
                if (id.isNotEmpty()) putExtra("entryId", id)
            },
        )
        return views
    }

    override fun getLoadingView(): RemoteViews? = null
    override fun getViewTypeCount(): Int = 1
    override fun getItemId(position: Int): Long = position.toLong()
    override fun hasStableIds(): Boolean = false

    private fun loadPhotoFan(paths: List<String>, totalCount: Int): Bitmap? {
        val bitmaps = paths.take(3).mapNotNull { loadSquareBitmap(it, 96) }
        if (bitmaps.isEmpty()) return null
        if (bitmaps.size == 1) {
            val single = roundBitmap(bitmaps.first(), 108, 20f)
            bitmaps.first().recycle()
            return single
        }

        val outW = 144
        val outH = 120
        val out = Bitmap.createBitmap(outW, outH, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)

        val cardW = 72f
        val cardH = 88f
        val radius = 14f
        val shadowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.argb(46, 15, 23, 42)
        }
        val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
        }
        val imgPaint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)

        val specs = if (bitmaps.size == 2) {
            listOf(
                Triple(-11f, -12f, 2f),
                Triple(9f, 12f, 0f),
            )
        } else {
            listOf(
                Triple(-14f, -20f, 4f),
                Triple(-1f, 0f, -2f),
                Triple(13f, 20f, 3f),
            )
        }

        for ((index, bmp) in bitmaps.withIndex()) {
            val (angle, dx, dy) = specs[index]
            val rounded = roundBitmap(bmp, 96, radius)
            bmp.recycle()

            canvas.save()
            val cx = outW / 2f + dx
            val cy = outH / 2f + dy
            canvas.translate(cx, cy)
            canvas.rotate(angle)

            val halfW = cardW / 2f
            val halfH = cardH / 2f
            canvas.drawRoundRect(
                RectF(-halfW, -halfH + 3f, halfW, halfH + 3f),
                radius,
                radius,
                shadowPaint,
            )
            canvas.drawRoundRect(
                RectF(-halfW - 3f, -halfH - 3f, halfW + 3f, halfH + 3f),
                radius + 2f,
                radius + 2f,
                borderPaint,
            )
            canvas.drawBitmap(
                rounded,
                Rect(0, 0, rounded.width, rounded.height),
                RectF(-halfW, -halfH, halfW, halfH),
                imgPaint,
            )
            canvas.restore()
            rounded.recycle()
        }

        if (totalCount > 3) {
            val badgePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#0B8765")
            }
            val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                textSize = 22f
                isFakeBoldText = true
                textAlign = Paint.Align.CENTER
            }
            val bx = outW - 22f
            val by = outH - 18f
            canvas.drawRoundRect(RectF(bx - 18f, by - 13f, bx + 18f, by + 13f), 13f, 13f, badgePaint)
            canvas.drawText("+${totalCount - 3}", bx, by + 7f, textPaint)
        }

        return out
    }

    private fun loadSquareBitmap(path: String, targetPx: Int): Bitmap? {
        if (path.isBlank()) return null
        val file = File(path)
        if (!file.exists() || !file.isFile) return null
        return runCatching {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(path, bounds)
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
            var sample = 1
            while (bounds.outWidth / (sample * 2) >= targetPx && bounds.outHeight / (sample * 2) >= targetPx) {
                sample *= 2
            }
            val decoded = BitmapFactory.decodeFile(
                path,
                BitmapFactory.Options().apply { inSampleSize = sample },
            ) ?: return null
            val size = minOf(decoded.width, decoded.height)
            val xOff = (decoded.width - size) / 2
            val yOff = (decoded.height - size) / 2
            val square = Bitmap.createBitmap(decoded, xOff, yOff, size, size)
            val scaled = Bitmap.createScaledBitmap(square, targetPx, targetPx, true)
            if (square != decoded) square.recycle()
            if (scaled != square) square.recycle()
            decoded.recycle()
            scaled
        }.getOrNull()
    }

    private fun roundBitmap(src: Bitmap, outSize: Int, radius: Float): Bitmap {
        val scaled = if (src.width == outSize && src.height == outSize) {
            src
        } else {
            Bitmap.createScaledBitmap(src, outSize, outSize, true)
        }
        val output = Bitmap.createBitmap(outSize, outSize, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(output)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val rect = Rect(0, 0, outSize, outSize)
        canvas.drawRoundRect(RectF(rect), radius, radius, paint)
        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        canvas.drawBitmap(scaled, rect, rect, paint)
        if (scaled != src) scaled.recycle()
        return output
    }
}

open class BaseCashFlowWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        CashFlowWidgetUpdater.updateProvider(context, appWidgetManager, javaClass, appWidgetIds)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        CashFlowWidgetUpdater.updateProvider(context, appWidgetManager, javaClass, intArrayOf(appWidgetId))
    }
}

class TodayExpenseWidgetProvider : BaseCashFlowWidgetProvider()

class QuickQrWidgetProvider : BaseCashFlowWidgetProvider()

class MonthSummaryWidgetProvider : BaseCashFlowWidgetProvider()

class BudgetProgressWidgetProvider : BaseCashFlowWidgetProvider()

class RecentTransactionsWidgetProvider : BaseCashFlowWidgetProvider()

class QuickActionsWidgetProvider : BaseCashFlowWidgetProvider()
