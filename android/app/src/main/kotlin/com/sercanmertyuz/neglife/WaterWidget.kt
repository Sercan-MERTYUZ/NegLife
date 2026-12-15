package com.sercanmertyuz.neglife

import android.animation.ValueAnimator
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Bundle
import android.os.SystemClock
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Calendar
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/** Denizin küçük hâli. Veriyi Dart tarafındaki publishWidget yazar. */
class WaterWidget : HomeWidgetProvider() {

    private class State(data: SharedPreferences) {
        private val fields = data.getString("state", null)?.split("|")?.map { it.toLong() }
            ?: listOf(0L, 0L, 2500L, 200L, 330L, 500L)
        private val raw = fields.take(6).map { it.toInt() }
        val today = dayOf(System.currentTimeMillis())

        /** Uygulamanın henüz kendi kayıtlarına almadığı dokunuşlar. */
        private val waiting = Inbox.read(data).filter { it.at > (fields.getOrNull(6) ?: 0) }

        // Gece yarısından sonra uygulama açılmadıysa dünün toplamı gösterilmez.
        val total = (if (raw[0] == today) raw[1] else 0) +
            waiting.filter { dayOf(it.at) == today }.sumOf { it.ml }
        val goal = raw[2]
        val cups = raw.subList(3, 6)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) = show(context, appWidgetManager, appWidgetIds, widgetData,
        widgetData.getBoolean("animate", false)) { goAsync() }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_DRINK) return super.onReceive(context, intent)
        // Önce diske yaz, sonra göster, en son uygulamanın kayıtlarına işlet.
        // Böylece arka plan işi aksasa bile içilen su kaybolmaz.
        val data = HomeWidgetPlugin.getData(context)
        Inbox.add(data, intent.getIntExtra(EXTRA_ML, 0))
        val manager = AppWidgetManager.getInstance(context)
        val ids = manager.getAppWidgetIds(ComponentName(context, WaterWidget::class.java))
        show(context, manager, ids, data, true) { null }
        InboxRunner.run(context.applicationContext, goAsync())
    }

    private fun show(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
        wantsAnimation: Boolean,
        hold: () -> PendingResult?,
    ) {
        val state = State(widgetData)
        // Aynı miktara giden animasyon sürüyorsa yarıda kesilmez.
        if (target.get() == state.total) return

        val own = context.getSharedPreferences("widget", Context.MODE_PRIVATE)
        val before = if (own.getInt("day", 0) == state.today) own.getInt("total", 0) else 0
        own.edit().putInt("day", state.today).putInt("total", state.total).apply()

        val animate = wantsAnimation &&
            state.total > before && ValueAnimator.areAnimatorsEnabled()
        val run = generation.incrementAndGet()
        if (!animate) {
            target.set(-1)
            for (id in appWidgetIds) draw(context, appWidgetManager, id, state)
            return
        }
        target.set(state.total)
        val pending = hold()
        worker.execute {
            try {
                play(context, appWidgetManager, appWidgetIds, before, state, run)
            } finally {
                target.compareAndSet(state.total, -1)
                pending?.finish()
            }
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context, manager: AppWidgetManager, id: Int, options: Bundle,
    ) = draw(context, manager, id, State(HomeWidgetPlugin.getData(context)))

    /** Widget'lar kendiliğinden hareket edemez; kareler tek tek gönderilir. */
    private fun play(
        context: Context, manager: AppWidgetManager, ids: IntArray,
        from: Int, state: State, run: Int,
    ) {
        val start = SystemClock.uptimeMillis()
        while (true) {
            // Yeni bir dokunuş geldiyse sahneyi ona bırak.
            if (generation.get() != run) return
            val began = SystemClock.uptimeMillis()
            val t = (began - start) / 1000f
            if (t >= DURATION) break
            for (id in ids) {
                val (w, h) = size(manager, id)
                val views = RemoteViews(context.packageName, R.layout.water_widget)
                views.setImageViewBitmap(
                    R.id.sea, SeaPainter(context, w, h).frame(from, state.total, state.goal, t))
                manager.partiallyUpdateAppWidget(id, views)
            }
            val spent = SystemClock.uptimeMillis() - began
            if (spent < FRAME_MS) SystemClock.sleep(FRAME_MS - spent)
        }
        if (generation.get() == run) for (id in ids) draw(context, manager, id, state)
    }

    private fun size(manager: AppWidgetManager, id: Int): Pair<Int, Int> {
        val options = manager.getAppWidgetOptions(id)
        fun dp(key: String, fallback: Int) = options.getInt(key).takeIf { it > 0 } ?: fallback
        return dp(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 300) to
            dp(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 150)
    }

    private fun draw(context: Context, manager: AppWidgetManager, id: Int, state: State) {
        val (w, h) = size(manager, id)
        val views = RemoteViews(context.packageName, R.layout.water_widget)
        views.setImageViewBitmap(
            R.id.sea, SeaPainter(context, w, h).frame(state.total, state.total, state.goal, DURATION))
        views.setContentDescription(
            R.id.sea, "Bugün ${state.total} ml içtin. Hedef ${state.goal} ml.")
        views.setOnClickPendingIntent(
            R.id.sea, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
        listOf(R.id.cup0, R.id.cup1, R.id.cup2).forEachIndexed { i, view ->
            val ml = state.cups[i]
            views.setTextViewText(view, "$ml ml")
            views.setContentDescription(view, "$ml ml su ekle")
            views.setOnClickPendingIntent(
                view,
                PendingIntent.getBroadcast(
                    context, i,
                    Intent(context, WaterWidget::class.java)
                        .setAction(ACTION_DRINK)
                        .putExtra(EXTRA_ML, ml)
                        .addFlags(Intent.FLAG_RECEIVER_FOREGROUND),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
        }
        manager.updateAppWidget(id, views)
    }

    companion object {
        /** Animasyonun saniye cinsinden süresi. */
        const val DURATION = 2.2f
        private const val FRAME_MS = 45L
        private const val ACTION_DRINK = "com.sercanmertyuz.neglife.DRINK"
        private const val EXTRA_ML = "ml"

        private fun dayOf(millis: Long) = Calendar.getInstance().run {
            timeInMillis = millis
            get(Calendar.YEAR) * 10000 + (get(Calendar.MONTH) + 1) * 100 + get(Calendar.DAY_OF_MONTH)
        }

        private val worker = Executors.newSingleThreadExecutor()
        private val generation = AtomicInteger()

        /** Sürmekte olan animasyonun vardığı toplam; yoksa -1. */
        private val target = AtomicInteger(-1)
    }
}
