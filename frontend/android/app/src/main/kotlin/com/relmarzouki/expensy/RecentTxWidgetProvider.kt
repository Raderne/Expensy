package com.relmarzouki.expensy

import android.content.SharedPreferences
import android.graphics.Color
import java.text.ParseException
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import kotlin.math.min
import kotlin.math.roundToInt

/// The latest transactions as Activity rows: solid category tile, note,
/// category and day, signed amount. Shows as many as fit. Opens Activity.
class RecentTxWidgetProvider : BlockWidgetProvider("recent", WidgetLook.DARK) {

    private class Row(
        val title: String,
        val sub: String,
        val amount: String,
        val income: Boolean,
        val color: Int,
        val glyph: Int?,
        val abbr: String,
    )

    override fun face(data: SharedPreferences, look: WidgetLook): WidgetFace {
        if (!signedIn(data)) {
            return emptyFace(
                "Sign in to Expensy", "Your activity shows up here.", "Open",
                "expensy://home", look,
            )
        }
        val count = data.getString("tx_count", "0")?.toIntOrNull() ?: 0
        if (count == 0) {
            return emptyFace(
                "Nothing here yet", "Your latest expenses show up here.", "Add one",
                "expensy://add", look,
            )
        }
        val rows = (0 until count).map { row(data, it) }

        return WidgetFace(
            "Latest. " + rows.joinToString(". ") { "${it.title}, ${it.amount}, ${it.sub}" },
            "expensy://transactions",
        ) {
            val colored = look == WidgetLook.COLOR
            val ink = if (colored) Color.WHITE else Palette.ink
            val soft = if (colored) Palette.alpha(Color.WHITE, 0.86f) else look.soft
            block(if (colored) Palette.violet else look.card)

            val pad = min(18f, h * 0.12f)
            val header = h >= 118f
            val top = if (header) pad + 26f else pad
            if (header) text("Latest", pad, pad + 10f, 15f, 800, ink)

            val space = h - top - pad
            val shown = (space / 44f).toInt().coerceIn(1, rows.size)
            // Spread the rows out, but not so far they stop reading as a list.
            val step = min(space / shown, 60f)
            val tile = min(40f, step - 6f)
            for (i in 0 until shown) {
                val r = rows[i]
                val cy = top + step * i + step / 2
                block(r.color, pad, cy - tile / 2, tile, tile, tile * 0.32f)
                val on = Palette.onFill(r.color)
                if (r.glyph != null) {
                    icon(r.glyph, pad + tile / 2, cy, tile * 0.5f, on)
                } else {
                    val abbrWidth = measure(r.abbr, 13f, 800)
                    text(r.abbr, pad + (tile - abbrWidth) / 2, cy, 13f, 800, on)
                }
                val amountInk =
                    if (!r.income) ink else if (colored) Palette.lime else Palette.green
                val amountWidth = text(
                    r.amount, w - pad, cy, 15f, 800, amountInk, w * 0.4f, 11f, alignEnd = true,
                )
                val x = pad + tile + 12f
                val room = w - pad - amountWidth - 10f - x
                text(r.title, x, cy - 9f, 14f, 700, ink, room)
                text(r.sub, x, cy + 9f, 12f, 600, soft, room)
            }
        }
    }

    private fun row(data: SharedPreferences, i: Int): Row {
        fun s(key: String) = data.getString("tx${i}_$key", "") ?: ""
        val label = s("label")
        val note = s("note").trim()
        val day = relativeDay(s("date"))
        return Row(
            title = note.ifEmpty { label },
            sub = if (note.isEmpty()) day else "$label · $day",
            amount = s("amount"),
            income = data.getBoolean("tx${i}_income", false),
            color = Palette.parse(s("color"), Palette.violet),
            glyph = s("icon").toIntOrNull(),
            abbr = s("abbr"),
        )
    }

    /// "2026-12-05" becomes Today, Yesterday, 3 days ago or Dec 5, read against
    /// today's date. Text saved by older versions passes through unchanged.
    private fun relativeDay(raw: String): String {
        val date = try {
            SimpleDateFormat("yyyy-MM-dd", Locale.US).parse(raw)
        } catch (_: ParseException) {
            null
        } ?: return raw
        val today = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        // Rounded: a daylight-saving switch makes a day 23 or 25 hours long.
        val days = ((today.timeInMillis - date.time) / 86_400_000.0).roundToInt()
        return when (days) {
            0 -> "Today"
            1 -> "Yesterday"
            in 2..6 -> "$days days ago"
            else -> SimpleDateFormat("MMM d", Locale.US).format(date)
        }
    }
}
