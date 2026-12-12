package com.relmarzouki.expensy

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import kotlin.math.min

/// The three looks from Me → Widgets.
enum class WidgetLook {
    COLOR, DARK, GLASS;

    /// Card color for the two dark looks.
    val card: Int
        get() = if (this == GLASS) Palette.alpha(Palette.ground, 0.62f) else Palette.surface

    /// Secondary text on that card; brighter when the wallpaper shows through.
    val soft: Int
        get() = if (this == GLASS) Color.parseColor("#DEDDE6") else Palette.muted

    val track: Int
        get() = Palette.alpha(Color.WHITE, 0.16f)
}

/// What one widget shows: how to draw it, what a screen reader says, and
/// where a tap goes.
class WidgetFace(
    val description: String,
    val link: String,
    val draw: WidgetPainter.() -> Unit,
)

/// Shared plumbing for the home-screen widgets. Subclasses only describe a
/// [WidgetFace]; this class sizes it, paints it and wires up the tap.
abstract class BlockWidgetProvider(
    private val prefix: String,
    private val defaultLook: WidgetLook = WidgetLook.COLOR,
) : HomeWidgetProvider() {

    abstract fun face(data: SharedPreferences, look: WidgetLook): WidgetFace

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val look = when (widgetData.getString("wcfg_${prefix}_look", null)) {
            "color" -> WidgetLook.COLOR
            "dark" -> WidgetLook.DARK
            "glass" -> WidgetLook.GLASS
            else -> defaultLook
        }
        val face = face(widgetData, look)
        val tap = HomeWidgetLaunchIntent.getActivity(
            context, MainActivity::class.java, Uri.parse(face.link),
        )

        fun viewsFor(w: Float, h: Float) =
            RemoteViews(context.packageName, R.layout.widget_block).apply {
                setImageViewBitmap(
                    R.id.widget_block, WidgetPainter.paint(context, w, h, face.draw),
                )
                setContentDescription(R.id.widget_block, face.description)
                setOnClickPendingIntent(R.id.widget_block, tap)
            }

        for (id in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(id)
            val sizes = exactSizes(options)
            val views = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && sizes.isNotEmpty()) {
                RemoteViews(sizes.associateWith { viewsFor(it.width, it.height) })
            } else {
                // Portrait: the narrowest width goes with the tallest height.
                val w = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
                val h = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
                viewsFor(if (w > 0) w.toFloat() else 250f, if (h > 0) h.toFloat() else 120f)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    /// Repaint at the new size after the user resizes the widget.
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        onUpdate(context, appWidgetManager, intArrayOf(appWidgetId))
    }

    /// The sizes the launcher will use, one per orientation (Android 12+).
    private fun exactSizes(options: Bundle): List<SizeF> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return emptyList()
        @Suppress("DEPRECATION")
        val sizes = options.getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
        return sizes.orEmpty().filter { it.width > 0 && it.height > 0 }.distinct().take(2)
    }
}

/// False once the app has signed out, or when it was never opened.
fun signedIn(data: SharedPreferences): Boolean =
    data.getBoolean("signed_in", data.contains("budget_is_set"))

/// A title, a line of help and a lime button, for widgets with no data yet.
fun emptyFace(
    title: String,
    help: String,
    button: String,
    link: String,
    look: WidgetLook,
): WidgetFace = WidgetFace("$title. $help", link) {
    val colored = look == WidgetLook.COLOR
    val ink = if (colored) Color.WHITE else Palette.ink
    block(if (colored) Palette.violet else look.card)

    val pad = min(18f, h * 0.2f)
    val buttonWidth = measure(button, 13f, 800) + 28f
    if (h < 100f) {
        // Only room for the title.
        text(title, pad, h / 2, 15f, 800, ink, w - pad * 2, 11f)
    } else if (w >= 250f) {
        val room = w - pad * 3 - buttonWidth
        text(title, pad, h / 2 - 11f, 16f, 800, ink, room, 12f)
        text(help, pad, h / 2 + 11f, 13f, 600, Palette.alpha(ink, 0.84f), room, 10f)
        val left = w - pad - buttonWidth
        block(Palette.lime, left, h / 2 - 20f, buttonWidth, 40f, 14f)
        text(button, left + 14f, h / 2, 13f, 800, Palette.ground)
    } else {
        text(title, pad, pad + 10f, 16f, 800, ink, w - pad * 2, 11f)
        val width = min(buttonWidth, w - pad * 2)
        block(Palette.lime, pad, h - pad - 40f, width, 40f, 14f)
        text(button, pad + 14f, h - pad - 20f, 13f, 800, Palette.ground, width - 28f, 10f)
    }
}
