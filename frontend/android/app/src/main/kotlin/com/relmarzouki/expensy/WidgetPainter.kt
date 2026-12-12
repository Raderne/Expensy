package com.relmarzouki.expensy

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.text.TextPaint
import android.text.TextUtils
import kotlin.math.min
import kotlin.math.sqrt

/// The app's Color Block palette (mirrors lib/core/theme/app_colors.dart).
object Palette {
    val violet = Color.parseColor("#6C4BFF")
    val violetInk = Color.parseColor("#A99BFF")
    val lime = Color.parseColor("#C8F560")
    val amber = Color.parseColor("#FBBF24")
    val coral = Color.parseColor("#FF6B6B")
    val green = Color.parseColor("#3DDC97")
    val ground = Color.parseColor("#0E0E12")
    val surface = Color.parseColor("#18181F")
    val ink = Color.parseColor("#F5F5F7")
    val muted = Color.parseColor("#A09FAD")

    fun alpha(color: Int, a: Float): Int =
        (color and 0x00FFFFFF) or ((a * 255).toInt().coerceIn(0, 255) shl 24)

    /// Same rule as AppColors.onFill: dark text on bright fills, white on deep.
    fun onFill(color: Int): Int =
        if (Color.luminance(color) > 0.25f) ground else Color.WHITE

    /// A hue drawn as an icon or bar on a dark ground; deep hues are lifted.
    fun onDark(color: Int): Int {
        if (Color.luminance(color) > 0.12f) return color
        val hsv = FloatArray(3)
        Color.colorToHSV(color, hsv)
        hsv[1] = hsv[1] * 0.6f
        hsv[2] = 1f
        return Color.HSVToColor(hsv)
    }

    fun parse(hex: String?, fallback: Int): Int = try {
        if (hex.isNullOrBlank()) fallback else Color.parseColor(hex)
    } catch (_: IllegalArgumentException) {
        fallback
    }
}

/// Draws one widget. All measures are in dp; the canvas is scaled to pixels.
///
/// RemoteViews can't use a bundled font or recolor shapes freely, so each
/// widget is painted as a single picture at its exact size.
class WidgetPainter private constructor(
    private val context: Context,
    private val canvas: Canvas,
    val w: Float,
    val h: Float,
) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    // Linear metrics: text is laid out in dp and scaled up, so letter and word
    // gaps must not be rounded to whole dp.
    private val textPaint = TextPaint(
        Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG or Paint.LINEAR_TEXT_FLAG,
    )

    fun block(
        color: Int,
        x: Float = 0f,
        y: Float = 0f,
        width: Float = w,
        height: Float = h,
        radius: Float = min(28f, height * 0.36f),
    ) {
        paint.color = color
        canvas.drawRoundRect(RectF(x, y, x + width, y + height), radius, radius, paint)
    }

    /// One line of text centered on [cy]. Returns its drawn width. Text wider
    /// than [maxWidth] first shrinks down to [minSize], then gets an ellipsis.
    fun text(
        value: String,
        x: Float,
        cy: Float,
        size: Float,
        weight: Int,
        color: Int,
        maxWidth: Float = w,
        minSize: Float = size,
        alignEnd: Boolean = false,
    ): Float {
        val full = measure(value, size, weight)
        textPaint.color = color
        if (full > maxWidth && full > 0f) {
            textPaint.textSize = (size * maxWidth / full).coerceIn(min(minSize, size), size)
        }
        val line = TextUtils.ellipsize(
            value, textPaint, maxWidth.coerceAtLeast(0f) + 0.5f, TextUtils.TruncateAt.END,
        ).toString()
        val lineWidth = textPaint.measureText(line)
        canvas.drawText(line, if (alignEnd) x - lineWidth else x, baseline(cy), textPaint)
        return lineWidth
    }

    /// Width of [value]; also leaves the pen set to that size and weight.
    fun measure(value: String, size: Float, weight: Int): Float {
        textPaint.typeface = font(context, weight)
        textPaint.textSize = size
        // Large figures sit a little tighter, like the app's money style.
        textPaint.letterSpacing = if (size >= 20f) -0.03f else 0f
        return textPaint.measureText(value)
    }

    /// A Material icon from the font Flutter already ships, so widgets show
    /// the very same category and goal icons as the app.
    fun icon(codePoint: Int, cx: Float, cy: Float, size: Float, color: Int) {
        textPaint.typeface = iconFont(context) ?: return
        textPaint.letterSpacing = 0f
        textPaint.textSize = size
        textPaint.color = color
        val glyph = String(Character.toChars(codePoint))
        canvas.drawText(glyph, cx - textPaint.measureText(glyph) / 2, baseline(cy), textPaint)
    }

    private fun baseline(cy: Float): Float {
        val fm = textPaint.fontMetrics
        return cy - (fm.ascent + fm.descent) / 2
    }

    fun plus(cx: Float, cy: Float, size: Float, color: Int) {
        paint.color = color
        paint.strokeWidth = size * 0.13f
        paint.strokeCap = Paint.Cap.ROUND
        val r = size * 0.36f
        canvas.drawLine(cx - r, cy, cx + r, cy, paint)
        canvas.drawLine(cx, cy - r, cx, cy + r, paint)
    }

    /// Rounded label with its right edge at [right]. Returns its width.
    fun pill(value: String, right: Float, cy: Float, fill: Int): Float {
        val width = measure(value, 12f, 800) + 20f
        block(fill, right - width, cy - 12f, width, 24f, 12f)
        text(value, right - width + 10f, cy, 12f, 800, Palette.ground)
        return width
    }

    fun bar(
        x: Float,
        cy: Float,
        width: Float,
        fraction: Float,
        fill: Int,
        track: Int,
        marker: Float? = null,
        markerColor: Int = fill,
        height: Float = 10f,
    ) {
        val top = cy - height / 2
        block(track, x, top, width, height, height / 2)
        val f = fraction.coerceIn(0f, 1f)
        if (f > 0f) {
            block(fill, x, top, (width * f).coerceAtLeast(height), height, height / 2)
        }
        if (marker != null) {
            val mx = (x + width * marker - 1.5f).coerceIn(x, x + width - 3f)
            block(markerColor, mx, top - 4f, 3f, height + 8f, 1.5f)
        }
    }

    companion object {
        /// RemoteViews refuse pictures past about 1.5 screens in total, and
        /// two orientations are sent at once. This keeps each well under that.
        private const val MAX_PIXELS = 1_200_000f

        private val fonts = HashMap<String, Typeface?>()

        fun paint(
            context: Context,
            w: Float,
            h: Float,
            draw: WidgetPainter.() -> Unit,
        ): Bitmap {
            val density = context.resources.displayMetrics.density
            val scale = min(density, sqrt(MAX_PIXELS / (w * h)))
            val bitmap = Bitmap.createBitmap(
                (w * scale).toInt().coerceAtLeast(1),
                (h * scale).toInt().coerceAtLeast(1),
                Bitmap.Config.ARGB_8888,
            )
            val canvas = Canvas(bitmap)
            canvas.scale(scale, scale)
            WidgetPainter(context, canvas, w, h).draw()
            return bitmap
        }

        private fun font(context: Context, weight: Int): Typeface =
            asset(context, "fonts/PlusJakartaSans-$weight.ttf") ?: Typeface.DEFAULT_BOLD

        private fun iconFont(context: Context): Typeface? =
            asset(context, "flutter_assets/fonts/MaterialIcons-Regular.otf")

        private fun asset(context: Context, path: String): Typeface? = fonts.getOrPut(path) {
            try {
                Typeface.createFromAsset(context.assets, path)
            } catch (_: RuntimeException) {
                null
            }
        }
    }
}
