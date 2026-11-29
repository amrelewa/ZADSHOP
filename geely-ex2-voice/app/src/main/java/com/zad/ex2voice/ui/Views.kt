package com.zad.ex2voice.ui

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.os.SystemClock
import android.view.View
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/** Full-screen animated sky behind everything. */
class WeatherView(context: Context) : View(context) {

    enum class Mode { SUN, CLOUD, RAIN, NIGHT }

    var mode: Mode = Mode.SUN
        set(value) { if (field != value) { field = value; skyShader = null; invalidate() } }

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private var skyShader: Shader? = null
    private val start = SystemClock.uptimeMillis()

    private fun rnd(i: Int, k: Int): Float {
        val x = sin(i * 12.9898 + k * 78.233) * 43758.5453
        return (x - Math.floor(x)).toFloat()
    }

    private fun skyColors(): IntArray = when (mode) {
        Mode.SUN -> intArrayOf(0xFF2B6CB0.toInt(), 0xFF5E9FDB.toInt(), 0xFFA9D2F2.toInt())
        Mode.CLOUD -> intArrayOf(0xFF4A5A6C.toInt(), 0xFF7D8DA0.toInt(), 0xFFA8B4C2.toInt())
        Mode.RAIN -> intArrayOf(0xFF1D2733.toInt(), 0xFF34424F.toInt(), 0xFF4C5B69.toInt())
        Mode.NIGHT -> intArrayOf(0xFF050915.toInt(), 0xFF0F1A33.toInt(), 0xFF1C2A4A.toInt())
    }

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) { skyShader = null }

    override fun onDraw(c: Canvas) {
        val w = width.toFloat(); val h = height.toFloat()
        if (w <= 0f || h <= 0f) return
        val t = (SystemClock.uptimeMillis() - start) / 1000f

        if (skyShader == null) {
            skyShader = LinearGradient(0f, 0f, 0f, h, skyColors(), floatArrayOf(0f, 0.6f, 1f), Shader.TileMode.CLAMP)
        }
        paint.shader = skyShader
        c.drawRect(0f, 0f, w, h, paint)
        paint.shader = null

        when (mode) {
            Mode.SUN -> drawSun(c, w, h, t)
            Mode.CLOUD -> drawClouds(c, w, h, t, 0.85f)
            Mode.RAIN -> drawRain(c, w, h, t)
            Mode.NIGHT -> drawNight(c, w, h, t)
        }
        postInvalidateOnAnimation()
    }

    private fun drawSun(c: Canvas, w: Float, h: Float, t: Float) {
        val cx = w * 0.62f; val cy = h * 0.2f
        val pulse = 1f + 0.06f * sin(t * 1.0f)
        // soft halo
        paint.shader = RadialGradient(cx, cy, 300f * pulse,
            intArrayOf(0x8CFFECAA.toInt(), 0x38FFD678, 0x00FFC85A), floatArrayOf(0f, 0.35f, 1f), Shader.TileMode.CLAMP)
        c.drawCircle(cx, cy, 300f * pulse, paint)
        paint.shader = null
        // faint rotating rays
        paint.color = 0x14FFF0C8
        paint.strokeWidth = 10f
        paint.strokeCap = Paint.Cap.ROUND
        val rot = t * 0.07f
        for (i in 0 until 20) {
            val a = rot + i * (2 * PI / 20).toFloat()
            c.drawLine(cx + cos(a) * 95f, cy + sin(a) * 95f, cx + cos(a) * 210f, cy + sin(a) * 210f, paint)
        }
        // disc
        paint.shader = RadialGradient(cx - 18f, cy - 20f, 80f,
            intArrayOf(0xFFFFFDF2.toInt(), 0xFFFFF1B8.toInt(), 0xFFFFD36B.toInt(), 0xFFFFB845.toInt()),
            floatArrayOf(0f, 0.35f, 0.72f, 1f), Shader.TileMode.CLAMP)
        c.drawCircle(cx, cy, 68f, paint)
        paint.shader = null
    }

    private fun cloud(c: Canvas, x: Float, y: Float, s: Float, color: Int) {
        paint.color = color
        c.drawRoundRect(RectF(x, y + 30f * s, x + 220f * s, y + 82f * s), 26f * s, 26f * s, paint)
        c.drawCircle(x + 85f * s, y + 40f * s, 45f * s, paint)
        c.drawCircle(x + 145f * s, y + 48f * s, 35f * s, paint)
    }

    private fun drawClouds(c: Canvas, w: Float, h: Float, t: Float, alpha: Float) {
        val a = (alpha * 255).toInt()
        cloud(c, w * 0.55f + 30f * sin(t * 0.4f), h * 0.12f, 1.2f, Color.argb(a, 235, 240, 246))
        cloud(c, w * 0.22f + 30f * sin(t * 0.3f + 1f), h * 0.24f, 0.9f, Color.argb((a * 0.7f).toInt(), 235, 240, 246))
        cloud(c, w * 0.78f + 20f * sin(t * 0.35f + 2f), h * 0.32f, 0.7f, Color.argb((a * 0.55f).toInt(), 235, 240, 246))
    }

    private fun drawRain(c: Canvas, w: Float, h: Float, t: Float) {
        cloud(c, w * 0.5f, h * 0.06f, 1.5f, 0xE6909FB0.toInt())
        cloud(c, w * 0.2f, h * 0.12f, 1.1f, 0xCC8293A6.toInt())
        paint.color = 0xB3BED7F5.toInt()
        paint.strokeWidth = 2.5f
        for (i in 0 until 120) {
            val x = rnd(i, 1) * w
            val speed = 700f + rnd(i, 2) * 400f
            val y = ((rnd(i, 3) * (h + 60f) + t * speed) % (h + 60f)) - 40f
            c.drawLine(x, y, x - 4f, y + 22f, paint)
        }
    }

    private fun drawNight(c: Canvas, w: Float, h: Float, t: Float) {
        for (i in 0 until 60) {
            val a = 0.25f + 0.75f * (0.5f + 0.5f * sin(t * (0.6f + rnd(i, 7)) + rnd(i, 8) * 6f))
            paint.color = Color.argb((a * 255).toInt(), 255, 255, 255)
            c.drawCircle(rnd(i, 5) * w, rnd(i, 4) * h * 0.6f, 1.2f + rnd(i, 6) * 1.6f, paint)
        }
        val mx = w * 0.62f; val my = h * 0.18f
        paint.shader = RadialGradient(mx, my, 150f, intArrayOf(0x40DCE6FF, 0x00DCE6FF), null, Shader.TileMode.CLAMP)
        c.drawCircle(mx, my, 150f, paint)
        paint.shader = null
        paint.color = 0xFFF1F5FF.toInt()
        c.drawCircle(mx, my, 48f, paint)
        paint.color = 0xFF0A1330.toInt()
        c.drawCircle(mx + 20f, my - 12f, 42f, paint)
    }
}

/** Battery ring with a percentage. */
class RingView(context: Context) : View(context) {
    var fraction: Float = 0f
        set(v) { field = v.coerceIn(0f, 1f); invalidate() }
    var trackColor: Int = 0x33FFFFFF
    var color: Int = 0xFF3DDC97.toInt()
    private val p = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeCap = Paint.Cap.ROUND }

    override fun onDraw(c: Canvas) {
        val s = min(width, height).toFloat()
        val stroke = s * 0.1f
        p.strokeWidth = stroke
        val r = RectF(stroke / 2 + (width - s) / 2, stroke / 2 + (height - s) / 2,
            (width + s) / 2 - stroke / 2, (height + s) / 2 - stroke / 2)
        p.color = trackColor
        c.drawArc(r, 0f, 360f, false, p)
        p.color = color
        c.drawArc(r, -90f, 360f * fraction, false, p)
    }
}

/** Blue → red bar with a knob at [fraction]. Always drawn left-to-right (cold → hot). */
class TempBarView(context: Context) : View(context) {
    var fraction: Float = 0.5f
        set(v) { field = v.coerceIn(0f, 1f); invalidate() }
    var knobBorder: Int = 0xFF101820.toInt()
    private val p = Paint(Paint.ANTI_ALIAS_FLAG)

    override fun onDraw(c: Canvas) {
        val h = height.toFloat(); val w = width.toFloat()
        val barH = h * 0.4f
        val top = (h - barH) / 2
        p.shader = LinearGradient(0f, 0f, w, 0f,
            intArrayOf(0xFF2F80ED.toInt(), 0xFF7B6FE0.toInt(), 0xFFE5484D.toInt()), null, Shader.TileMode.CLAMP)
        c.drawRoundRect(RectF(h / 2, top, w - h / 2, top + barH), barH / 2, barH / 2, p)
        p.shader = null
        val x = h / 2 + (w - h) * fraction
        p.color = knobBorder
        c.drawCircle(x, h / 2, h / 2, p)
        p.color = Color.WHITE
        c.drawCircle(x, h / 2, h / 2 - h * 0.12f, p)
    }
}

/** N rising bars, the first [level] lit. */
class FanBarsView(context: Context) : View(context) {
    var level: Int = 0
        set(v) { field = v; invalidate() }
    var max: Int = 8
    var onColor: Int = 0xFF3FB8FF.toInt()
    var offColor: Int = 0x33FFFFFF
    private val p = Paint(Paint.ANTI_ALIAS_FLAG)

    override fun onDraw(c: Canvas) {
        val gap = width * 0.025f
        val bw = (width - gap * (max - 1)) / max
        for (i in 0 until max) {
            val bh = height * (0.35f + 0.65f * (i + 1) / max)
            // RTL screens still read fan strength left → right like the car.
            val x = i * (bw + gap)
            p.color = if (i < level) onColor else offColor
            c.drawRoundRect(RectF(x, height - bh, x + bw, height.toFloat()), bw * 0.3f, bw * 0.3f, p)
        }
    }
}

/**
 * Placeholder avatar until the 3D model (Filament/SceneView) is added. Breathes gently;
 * [talking] animates the mouth; [waving] raises the right hand toward the passenger.
 */
class AvatarView(context: Context) : View(context) {
    var talking = false
    var waving = false
    private val p = Paint(Paint.ANTI_ALIAS_FLAG)
    private val start = SystemClock.uptimeMillis()

    override fun onDraw(c: Canvas) {
        val t = (SystemClock.uptimeMillis() - start) / 1000f
        val s = min(width / 300f, height / 520f)
        c.save()
        c.translate((width - 300f * s) / 2, (height - 520f * s) / 2)
        c.scale(s, s)
        val breathe = 1f + 0.012f * sin(t * 2f)

        // ground glow
        p.shader = RadialGradient(150f, 500f, 120f, intArrayOf(0x663FB8FF, 0x003FB8FF), null, Shader.TileMode.CLAMP)
        c.drawOval(RectF(30f, 482f, 270f, 518f), p)
        p.shader = null

        val body = LinearGradient(0f, 150f, 0f, 340f, 0xFF5E7A99.toInt(), 0xFF26364A.toInt(), Shader.TileMode.CLAMP)
        // legs
        p.color = 0xFF1E2B3B.toInt()
        c.drawRoundRect(RectF(110f, 320f, 146f, 496f), 16f, 16f, p)
        c.drawRoundRect(RectF(154f, 320f, 190f, 496f), 16f, 16f, p)
        // torso
        c.save()
        c.scale(1f, breathe, 150f, 330f)
        p.shader = body
        c.drawRoundRect(RectF(98f, 160f, 202f, 336f), 46f, 46f, p)
        // arms
        c.drawRoundRect(RectF(76f, 172f, 102f, 312f), 13f, 13f, p)
        if (waving) {
            c.save()
            c.rotate(-160f + 14f * sin(t * 10f), 210f, 180f)
            c.drawRoundRect(RectF(197f, 172f, 223f, 312f), 13f, 13f, p)
            c.restore()
        } else {
            c.drawRoundRect(RectF(198f, 172f, 224f, 312f), 13f, 13f, p)
        }
        p.shader = null
        c.restore()
        // neck + head
        p.color = 0xFF6E859D.toInt()
        c.drawRect(138f, 128f, 162f, 162f, p)
        p.shader = RadialGradient(135f, 55f, 70f, 0xFFD3DEE9.toInt(), 0xFF6E859D.toInt(), Shader.TileMode.CLAMP)
        val headX = if (waving) 8f else 0f
        c.drawCircle(150f + headX, 72f, 48f, p)
        p.shader = null
        // eyes
        p.color = 0xFF1B2838.toInt()
        val blink = if ((t % 4f) < 0.12f) 1.5f else 5f
        c.drawOval(RectF(130f + headX * 1.5f, 66f - blink, 140f + headX * 1.5f, 66f + blink), p)
        c.drawOval(RectF(160f + headX * 1.5f, 66f - blink, 170f + headX * 1.5f, 66f + blink), p)
        // mouth
        if (talking) {
            val open = 3f + 7f * (0.5f + 0.5f * sin(t * 22f))
            c.drawOval(RectF(140f + headX, 94f - open / 2, 160f + headX, 94f + open / 2), p)
        } else {
            p.style = Paint.Style.STROKE
            p.strokeWidth = 4f
            p.strokeCap = Paint.Cap.ROUND
            val mouth = Path().apply { moveTo(137f + headX, 92f); quadTo(150f + headX, 102f, 163f + headX, 92f) }
            c.drawPath(mouth, p)
            p.style = Paint.Style.FILL
        }
        c.restore()
        postInvalidateOnAnimation()
    }
}

/**
 * One car window you can drag: up = close, down = open. Shows the glass level and "%".
 * [position] is 0 (closed) … 100 (fully open). [onSet] fires on release with the new %.
 */
class WindowSliderView(context: Context, private val label: String) : View(context) {

    /** Car-reported position; the drawing glides toward it instead of jumping. */
    var position: Int = 0
        set(v) { if (!dragging) { field = v.coerceIn(0, 100); invalidate() } }
    var onSet: ((Int) -> Unit)? = null
    var frameColor: Int = 0x55FFFFFF
    var glassColor: Int = 0xFF3FB8FF.toInt()
    var textColor: Int = Color.WHITE
    var mutedColor: Int = 0xFFB0BECC.toInt()
    /** Texts (set from the app language). */
    var closedText: String = "مقفول"
    var percentSign: String = "٪"
    /** Mirror the slanted edge for right-side windows. */
    var slantRight = false

    private var dragging = false
    private var dragPos = 0
    /** What is drawn: eases toward the target every frame (calm motion). */
    private var shown = -1f
    private var downY = 0f
    private var downPos = 0
    private var moved = false
    private val p = Paint(Paint.ANTI_ALIAS_FLAG)
    private val density = context.resources.displayMetrics.density

    private fun shape(l: Float, t: Float, r: Float, b: Float): Path {
        val slant = (r - l) * 0.28f
        return Path().apply {
            if (slantRight) {
                moveTo(l, t); lineTo(r - slant, t); lineTo(r, t + slant * 0.9f); lineTo(r, b); lineTo(l, b)
            } else {
                moveTo(l + slant, t); lineTo(r, t); lineTo(r, b); lineTo(l, b); lineTo(l, t + slant * 0.9f)
            }
            close()
        }
    }

    override fun onDraw(c: Canvas) {
        val pad = 6f * density
        val top = 36f * density
        val l = pad; val r = width - pad; val t = top; val b = height - 40f * density
        val target = (if (dragging) dragPos else position).toFloat()
        if (shown < 0f) shown = target
        // ease ~12% of the remaining distance per frame
        shown += (target - shown) * 0.12f
        if (kotlin.math.abs(target - shown) < 0.3f) shown = target else postInvalidateOnAnimation()
        val pos = Math.round(shown)
        val path = shape(l, t, r, b)

        // glass rises from the bottom; open part (top) stays empty
        c.save()
        c.clipPath(path)
        val glassTop = t + (b - t) * pos / 100f
        p.style = Paint.Style.FILL
        p.shader = LinearGradient(0f, glassTop, 0f, b,
            (glassColor and 0x00FFFFFF) or 0x99000000.toInt(), (glassColor and 0x00FFFFFF) or 0x44000000, Shader.TileMode.CLAMP)
        c.drawRect(l, glassTop, r, b, p)
        p.shader = null
        // glass top edge
        p.color = glassColor
        c.drawRect(l, glassTop, r, glassTop + 3f * density, p)
        c.restore()

        // frame
        p.style = Paint.Style.STROKE
        p.strokeWidth = 2.5f * density
        p.color = if (dragging) glassColor else frameColor
        c.drawPath(path, p)
        p.style = Paint.Style.FILL

        // texts
        p.textAlign = Paint.Align.CENTER
        p.color = mutedColor
        p.textSize = 21f * density
        c.drawText(label, width / 2f, 24f * density, p)
        p.color = textColor
        p.textSize = 28f * density
        p.isFakeBoldText = true
        c.drawText(if (pos <= 2) closedText else "$pos$percentSign", width / 2f, height - 8f * density, p)
        p.isFakeBoldText = false
    }

    override fun onTouchEvent(e: android.view.MotionEvent): Boolean {
        val t = 36f * density
        val b = height - 40f * density
        // Relative, damped drag: the glass follows the finger at 60 % speed from where it was
        // (no jump to the touch point), in 5 % steps; a tap without moving does nothing.
        val slop = 10f * density
        when (e.actionMasked) {
            android.view.MotionEvent.ACTION_DOWN -> {
                parent?.requestDisallowInterceptTouchEvent(true)
                dragging = true; moved = false
                downY = e.y; downPos = position; dragPos = position
                invalidate(); return true
            }
            android.view.MotionEvent.ACTION_MOVE -> {
                val dy = e.y - downY
                if (!moved && kotlin.math.abs(dy) < slop) return true
                moved = true
                val raw = downPos + (dy / (b - t)) * 100f * 0.6f
                dragPos = ((Math.round(raw / 5f) * 5)).coerceIn(0, 100)
                invalidate(); return true
            }
            android.view.MotionEvent.ACTION_UP -> {
                dragging = false
                if (moved && dragPos != position) {
                    position = dragPos
                    onSet?.invoke(dragPos)
                }
                invalidate()
                return true
            }
            android.view.MotionEvent.ACTION_CANCEL -> { dragging = false; invalidate(); return true }
        }
        return super.onTouchEvent(e)
    }
}
