package com.sercanmertyuz.neglife

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import java.text.NumberFormat
import java.util.Calendar
import java.util.Locale
import kotlin.math.PI
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin

/** Widget'taki denizin tek bir karesini çizer. Ölçüler dp cinsindendir. */
class SeaPainter(private val context: Context, wDp: Int, hDp: Int) {
    private val w = wDp.toFloat()
    private val h = hDp.toFloat()
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private lateinit var canvas: Canvas

    private fun fill(color: Int) = paint.apply {
        shader = null
        style = Paint.Style.FILL
        this.color = color
    }

    private fun stroke(color: Int, width: Float) = fill(color).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeWidth = width
    }

    /** [t] saniyesinde, [from] ml'den [to] ml'ye yükselen deniz. */
    fun frame(from: Int, to: Int, goal: Int, t: Float): Bitmap {
        val scale = min(context.resources.displayMetrics.density, 2.25f)
        val bitmap = Bitmap.createBitmap(
            (w * scale).toInt(), (h * scale).toInt(), Bitmap.Config.ARGB_8888)
        canvas = Canvas(bitmap).apply { scale(scale, scale) }

        // Damla suya değince yükselme başlar.
        val f = ((t - FALL) / (WaterWidget.DURATION - FALL)).coerceIn(0f, 1f)
        val rise = 1 - (1 - f).pow(3)
        val total = from + (to - from) * rise
        val p = min(total / goal, 1f)
        // Balıkların yeri miktara bağlıdır; böylece animasyon bittiği yerde durur.
        val drift = total * .0007f
        val surface = h * (1 - (.42f + p * .42f))

        sky()
        wave(surface - 9, 3.5f, 2f + drift * 14, 0xBF6CC5D2.toInt())
        val water = wavePath(surface, 3f, drift * 22)
        fill(Color.WHITE).shader = LinearGradient(
            0f, surface, 0f, h, 0xFF0C8197.toInt(), 0xFF083149.toInt(), Shader.TileMode.CLAMP)
        canvas.drawPath(water, paint)

        canvas.save()
        canvas.clipPath(water)
        life(p, surface, h - BUTTONS, drift)
        bubbles(surface, drift, t - FALL)
        canvas.restore()

        splash(surface, t)
        numbers(total.toInt(), goal)
        return bitmap
    }

    private fun sky() {
        val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
        val (top, bottom) = when (hour) {
            in 6..8 -> 0xFF2A5799 to 0xFFF4B58C
            in 9..16 -> 0xFF1765AB to 0xFF97D2E7
            in 17..19 -> 0xFF383D7E to 0xFFF79C6C
            else -> 0xFF0A1136 to 0xFF28497F
        }
        fill(Color.WHITE).shader = LinearGradient(
            0f, 0f, 0f, h * .7f, top.toInt(), bottom.toInt(), Shader.TileMode.CLAMP)
        canvas.drawRect(0f, 0f, w, h, paint)
        val day = hour in 6..19
        canvas.drawCircle(
            w - 36, 30f, if (day) 14f else 11f,
            fill(if (day) 0xFFFFE6A0.toInt() else 0xFFE9EEF9.toInt()))
    }

    private fun wavePath(y: Float, amp: Float, shift: Float) = Path().apply {
        moveTo(0f, h)
        var x = 0f
        while (x <= w + 4) {
            lineTo(x, y + sin(x / w * 9f + shift) * amp + sin(x / w * 17f - shift) * amp * .4f)
            x += 4
        }
        lineTo(w + 4, h)
        close()
    }

    private fun wave(y: Float, amp: Float, shift: Float, color: Int) =
        canvas.drawPath(wavePath(y, amp, shift), fill(color))

    /** Uygulamadaki denizle aynı eşikler: %20, %40, %60, %80 ve %100. */
    private fun life(p: Float, top: Float, bottom: Float, drift: Float) {
        val depth = bottom - top
        fun y(d: Float) = top + 9 + (depth - 16) * d

        if (p >= 1f) whale(w * (.5f + sin(drift * 2) * .14f), y(.62f), (depth / 120f).coerceIn(.55f, .85f), drift)

        // Balıklar iki kenar arasında gidip gelir; widget durduğunda da görünürler.
        fun lane(seed: Float, speed: Float, from: Float, to: Float): Pair<Float, Int> {
            val f = (seed + drift * speed) % 2f
            val along = if (f < 1) f else 2 - f
            return w * (from + (to - from) * along) to (if (f < 1) 1 else -1)
        }

        val silver = 0xFFBFEAF0.toInt()
        val (trio, trioDir) = lane(.3f, 1f, .12f, .86f)
        for (i in 0 until 3) {
            fish(trio + (i - 1) * 16, y(.5f) + (i - 1) * 6, .42f, silver, trioDir > 0, i + drift * 30)
        }
        val (silverX, silverDir) = lane(.95f, .9f, .16f, .84f)
        school(p, .2f, .6f, 9, silverX, y(.8f), silverDir, silver, drift)
        val (yellowX, yellowDir) = lane(1.55f, .8f, .16f, .84f)
        school(p, .5f, .9f, 8, yellowX, y(.3f), yellowDir, 0xFFFFD866.toInt(), drift)
        for ((i, c) in CLOWNS.withIndex()) {
            if (p < (if (i < 3) .4f else .4f + (i - 2) * .12f)) continue
            val (clownX, clownDir) = lane(c[0], .7f, .06f, .94f)
            fish(clownX, y(c[1]), c[2], 0xFFFF8357.toInt(), clownDir > 0,
                c[0] * 9 + drift * 26, stripes = true)
        }
        if (p >= .6f) {
            jelly(w * .9f, y(.42f) + sin(drift * 20) * 3, 9f, drift)
            jelly(w * .5f, y(.55f) - sin(drift * 20) * 3, 6.5f, drift + 1)
        }
        if (p >= .8f) turtle(lane(.2f, .5f, .12f, .6f).first, y(.18f), drift)
    }

    private fun school(
        p: Float, from: Float, full: Float, count: Int,
        x: Float, y: Float, dir: Int, color: Int, drift: Float,
    ) {
        for (i in 0 until count) {
            val at = from + (full - from) * maxOf(0, i - count / 2) / count * 2
            if (p < at) continue
            val row = i % 3 - 1
            fish(x - dir * ((i - (count - 1) / 2f) * 8.5f + (if (row == 0) 0f else 3f)),
                y + row * 7.5f + (i % 2) * 2.5f, .42f + (i * 7 % 4) * .03f,
                color, dir > 0, i * 2.3f + drift * 34)
        }
    }

    private fun fish(
        x: Float, y: Float, s: Float, color: Int, right: Boolean, phase: Float,
        stripes: Boolean = false,
    ) {
        canvas.save()
        canvas.translate(x, y + sin(phase) * 2)
        canvas.scale(if (right) s else -s, s)
        val wag = sin(phase * 3) * 3
        canvas.drawPath(Path().apply {
            moveTo(-11f, 0f); lineTo(-21f, -7f + wag); quadTo(-17f, wag * .5f, -21f, 7f + wag); close()
        }, fill(color))
        val body = Path().apply {
            moveTo(15f, 0f)
            cubicTo(8f, -11f, -6f, -10f, -14f, 0f)
            cubicTo(-6f, 10f, 8f, 11f, 15f, 0f)
        }
        canvas.drawPath(body, paint)
        if (stripes) {
            canvas.save()
            canvas.clipPath(body)
            fill(Color.WHITE)
            canvas.drawRect(2f, -12f, 6f, 12f, paint)
            canvas.drawRect(-8f, -12f, -4.5f, 12f, paint)
            canvas.restore()
        }
        canvas.drawCircle(10f, -2f, 1.7f, fill(INK))
        canvas.restore()
    }

    private fun jelly(x: Float, y: Float, s: Float, drift: Float) {
        stroke(0xA6F3B7D3.toInt(), s * .14f)
        for (i in -2..2) {
            val path = Path().apply { moveTo(x + i * s * .36f, y) }
            for (k in 1..7) {
                path.lineTo(x + i * s * .36f + sin(drift * 40 + k * .8f + i) * s * .12f, y + k * s * .22f)
            }
            canvas.drawPath(path, paint)
        }
        canvas.drawPath(Path().apply {
            moveTo(x - s, y)
            cubicTo(x - s, y - s * 1.5f, x + s, y - s * 1.5f, x + s, y)
            quadTo(x, y + s * .35f, x - s, y)
        }, fill(0xE6F3B7D3.toInt()))
    }

    private fun turtle(x: Float, y: Float, drift: Float) {
        canvas.save()
        canvas.translate(x, y)
        canvas.scale(.5f, .5f)
        val skin = 0xFF9FD08A.toInt()
        canvas.drawOval(RectF(25f, -12f, 47f, 5f), fill(skin))
        canvas.drawCircle(40f, -5f, 2f, fill(INK))
        canvas.drawPath(Path().apply {
            moveTo(-30f, 6f); cubicTo(-24f, -26f, 22f, -26f, 30f, 6f); quadTo(0f, 16f, -30f, 6f)
        }, fill(0xFF4C8F62.toInt()))
        fill(0xFF74B57E.toInt())
        canvas.drawCircle(-13f, -5f, 5f, paint)
        canvas.drawCircle(1f, -9f, 6f, paint)
        canvas.drawCircle(15f, -4f, 5f, paint)
        canvas.translate(14f, 5f)
        canvas.rotate(30 + sin(drift * 36) * 25)
        canvas.drawOval(RectF(-6f, 0f, 6f, 28f), fill(skin))
        canvas.restore()
    }

    private fun whale(x: Float, y: Float, s: Float, drift: Float) {
        canvas.save()
        canvas.translate(x, y)
        canvas.scale(s, s)
        val wag = sin(drift * 22) * 8
        val blue = 0xFF3F7FA8.toInt()
        canvas.drawPath(Path().apply {
            moveTo(-60f, 2f)
            quadTo(-84f, wag * .5f, -92f, -22f + wag)
            quadTo(-104f, -24f + wag, -112f, -17f + wag)
            quadTo(-102f, -4f + wag, -95f, -3f + wag)
            quadTo(-106f, 4f + wag, -110f, 14f + wag)
            quadTo(-86f, 18f + wag * .5f, -56f, 18f)
            close()
        }, fill(blue))
        val body = Path().apply {
            moveTo(-66f, 8f)
            cubicTo(-46f, -28f, 20f, -41f, 56f, -20f)
            cubicTo(75f, -8f, 75f, 15f, 56f, 24f)
            cubicTo(20f, 36f, -33f, 31f, -66f, 8f)
        }
        canvas.drawPath(body, fill(blue))
        canvas.save()
        canvas.clipPath(body)
        canvas.drawOval(RectF(-33f, 10f, 87f, 54f), fill(0xFFD3E8EF.toInt()))
        canvas.restore()
        canvas.drawCircle(51f, 2f, 2.6f, fill(INK))
        canvas.translate(15f, 20f)
        canvas.rotate(28 + sin(drift * 22) * 12)
        canvas.drawOval(RectF(-7f, 0f, 7f, 27f), fill(0xFF32698D.toInt()))
        canvas.restore()
    }

    private fun bubbles(surface: Float, drift: Float, sinceSplash: Float) {
        val depth = h - surface
        for (i in 0 until 12) {
            val f = ((i * 53 % 100) / 100f + drift * (1 + i % 3 * .4f)) % 1f
            canvas.drawCircle(
                w * ((i * 37 % 100) / 100f), h - depth * f, 1.2f + i % 3 * .9f, fill(0x55FFFFFF))
        }
        val burst = sinceSplash / 1.4f
        if (burst <= 0 || burst >= 1) return
        val alpha = ((1 - burst) * 190).toInt()
        for (i in 0 until 14) {
            val dx = ((i * 41 % 100) / 100f - .5f) * 90 * (.4f + burst)
            val deep = (10 + i * 29 % 60) * sin(burst * PI.toFloat())
            canvas.drawCircle(w * DROP_X + dx, surface + deep, 1.5f + i % 4,
                fill(Color.argb(alpha, 255, 255, 255)))
        }
    }

    private fun splash(surface: Float, t: Float) {
        val x = w * DROP_X
        val light = 0xFFD6F5FA.toInt()
        if (t < FALL) {
            val f = t / FALL
            val y = surface * f * f
            canvas.drawPath(Path().apply {
                moveTo(x, y - 24)
                cubicTo(x + 3, y - 14, x + 9, y - 8, x + 9, y)
                arcTo(RectF(x - 9, y - 9, x + 9, y + 9), 0f, 180f)
                cubicTo(x - 9, y - 8, x - 3, y - 14, x, y - 24)
            }, fill(light))
            return
        }
        val f = (t - FALL) / .9f
        if (f >= 1) return
        for (i in 0 until 2) {
            val g = f * 1.2f - i * .2f
            if (g <= 0 || g >= 1) continue
            stroke(Color.argb(((1 - g) * 200).toInt(), 255, 255, 255), 2f)
            canvas.drawOval(
                RectF(x - 58 * g, surface - 8 * g, x + 58 * g, surface + 8 * g), paint)
        }
        for (i in -3..3) {
            if (i == 0) continue
            val lift = sin(f * PI.toFloat()) * (34 - 6 * kotlin.math.abs(i))
            canvas.drawCircle(x + i * 15 * f, surface - lift, 3.2f * (1 - f * .5f),
                fill(Color.argb(((1 - f) * 255).toInt(), 214, 245, 250)))
        }
    }

    private fun numbers(total: Int, goal: Int) {
        val number = NumberFormat.getIntegerInstance(Locale("tr"))
        fill(Color.WHITE)
        paint.typeface = font(context)
        paint.textSize = 44f
        paint.setShadowLayer(8f, 0f, 1f, 0x99062A40.toInt())
        val text = number.format(total)
        canvas.drawText(text, 18f, 45f, paint)
        val after = 18f + paint.measureText(text) + 8
        paint.textSize = 17f
        canvas.drawText("/ ${number.format(goal)} ml", after, 45f, paint)
        paint.clearShadowLayer()
    }

    private companion object {
        /** Damlanın suya düşme süresi (sn) ve yatay yeri. */
        const val FALL = .4f
        const val DROP_X = .72f

        /** Altta bardak butonlarının kapladığı yükseklik. */
        const val BUTTONS = 54f
        val INK = 0xFF0B2E42.toInt()

        /** Palyaço balıkları: başlangıç, derinlik, boy. */
        val CLOWNS = listOf(
            floatArrayOf(.3f, .5f, .72f),
            floatArrayOf(.75f, .7f, .58f),
            floatArrayOf(1.45f, .35f, .64f),
            floatArrayOf(1.8f, .85f, .55f),
            floatArrayOf(1.15f, .62f, .6f),
        )

        @Volatile private var cached: Typeface? = null

        fun font(context: Context): Typeface = cached ?: try {
            Typeface.createFromAsset(
                context.assets, "flutter_assets/assets/fonts/Baloo2-700.ttf").also { cached = it }
        } catch (_: RuntimeException) {
            Typeface.DEFAULT_BOLD
        }
    }
}
