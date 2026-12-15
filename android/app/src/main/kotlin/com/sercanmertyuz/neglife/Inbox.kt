package com.sercanmertyuz.neglife

import android.content.Context
import android.content.BroadcastReceiver
import android.content.SharedPreferences
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/**
 * Widget'tan eklenen, uygulamanın henüz kendi kayıtlarına almadığı içecekler.
 * "zaman:ml;zaman:ml" biçiminde saklanır; zaman aynı zamanda kimliktir.
 */
object Inbox {
    class Item(val at: Long, val ml: Int)

    fun read(data: SharedPreferences): List<Item> =
        data.getString("inbox", null).orEmpty().split(";").filter { it.isNotEmpty() }.map {
            val (at, ml) = it.split(":")
            Item(at.toLong(), ml.toInt())
        }

    @Synchronized
    fun add(data: SharedPreferences, ml: Int) {
        if (ml <= 0) return
        val seen = data.getString("state", null)?.split("|")?.getOrNull(6)?.toLong() ?: 0
        val items = read(data).filter { it.at > seen }
        // Zamanlar hep artar; aynı milisaniyedeki iki dokunuş karışmaz.
        val at = maxOf(System.currentTimeMillis(), seen + 1, (items.lastOrNull()?.at ?: 0) + 1)
        val text = (items + Item(at, ml)).joinToString(";") { "${it.at}:${it.ml}" }
        data.edit().putString("inbox", text).commit()
    }
}

/**
 * Ekran açmadan Dart tarafındaki widgetInbox fonksiyonunu çalıştırır. Dart
 * takılırsa motor kapatılır; kayıtlar Inbox'ta durduğu için bir sonraki
 * dokunuşta ya da uygulama açılınca işlenir. Yalnızca ana iş parçacığında.
 */
object InboxRunner {
    private const val RECEIVER_MS = 8_000L
    private const val STUCK_MS = 20_000L
    private const val IDLE_MS = 30_000L

    private val handler = Handler(Looper.getMainLooper())
    private val holding = mutableSetOf<BroadcastReceiver.PendingResult>()
    private var engine: FlutterEngine? = null
    private var channel: MethodChannel? = null
    private var ready = false
    private var busy = false
    private var again = false

    private val stop = Runnable {
        engine?.destroy()
        engine = null
        channel = null
        ready = false
        busy = false
        again = false
        releaseAll()
    }

    fun run(context: Context, pending: BroadcastReceiver.PendingResult?) {
        if (pending != null) {
            holding += pending
            handler.postDelayed({ release(pending) }, RECEIVER_MS)
        }
        when {
            engine == null -> start(context)
            ready -> drain()
            // Motor açılıyor; hazır olunca hepsini birden işleyecek.
        }
    }

    private fun start(context: Context) {
        watch(STUCK_MS)
        try {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(context)
            loader.ensureInitializationComplete(context, null)
            val engine = FlutterEngine(context).also { this.engine = it }
            // Alıcı, Dart başlamadan önce kurulur ki "ready" mesajı kaçmasın.
            channel = MethodChannel(engine.dartExecutor.binaryMessenger, "neglife/inbox").apply {
                setMethodCallHandler { call, result ->
                    if (call.method == "ready") {
                        ready = true
                        result.success(null)
                        drain()
                    } else {
                        result.notImplemented()
                    }
                }
            }
            engine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(
                    loader.findAppBundlePath(), "package:neglife/background.dart", "widgetInbox"))
        } catch (e: RuntimeException) {
            Log.e("NegLife", "Arka plan motoru açılamadı", e)
            stop.run()
        }
    }

    private fun drain() {
        if (busy) {
            again = true
            return
        }
        busy = true
        watch(STUCK_MS)
        channel?.invokeMethod("drain", null, object : MethodChannel.Result {
            override fun success(result: Any?) = done()
            override fun error(code: String, message: String?, details: Any?) = done()
            override fun notImplemented() = done()
        })
    }

    private fun done() {
        busy = false
        if (again) {
            again = false
            drain()
        } else {
            releaseAll()
            watch(IDLE_MS)
        }
    }

    private fun watch(millis: Long) {
        handler.removeCallbacks(stop)
        handler.postDelayed(stop, millis)
    }

    private fun release(pending: BroadcastReceiver.PendingResult) {
        if (holding.remove(pending)) pending.finish()
    }

    private fun releaseAll() = holding.toList().forEach(::release)
}
