package com.relmarzouki.expensy

import android.content.SharedPreferences
import android.graphics.Color
import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import kotlin.math.abs
import kotlin.math.min

/// The Home budget block on the home screen: what's left this month, the
/// daily allowance and the pace bar. Days and pace are worked out here from
/// today's date, so the widget stays right between app launches.
class BudgetWidgetProvider : BlockWidgetProvider("budget") {

    private enum class Pace { ON, AHEAD, OVER }

    override fun face(data: SharedPreferences, look: WidgetLook): WidgetFace {
        if (!signedIn(data)) {
            return emptyFace(
                "Sign in to Expensy", "Your budget shows up here.", "Open",
                "expensy://home", look,
            )
        }
        val budget = amount(data.getString("budget_amount", null))
        if (!data.getBoolean("budget_is_set", false) || budget <= 0) {
            return emptyFace(
                "Set a monthly budget", "See what you can spend a day.", "Set budget",
                "expensy://budget", look,
            )
        }

        val today = Calendar.getInstance()
        val monthName = SimpleDateFormat("MMMM", Locale.US).format(today.time)
        val savedMonth = data.getString("budget_month", null)
        // The month rolled over since the last sync: last month's spending
        // says nothing about this one, so ask for a refresh instead.
        if (!savedMonth.isNullOrEmpty() &&
            savedMonth != SimpleDateFormat("yyyy-MM", Locale.US).format(today.time)
        ) {
            return emptyFace(
                "Hello, $monthName", "Open Expensy to refresh.", "Open",
                "expensy://home", look,
            )
        }

        val spent = amount(data.getString("budget_spent", null))
        val billsPaid = amount(data.getString("budget_bills_paid", null))
        val billsDue = amount(data.getString("budget_bills_due", null))
        val left = budget - spent
        val day = today.get(Calendar.DAY_OF_MONTH)
        val days = today.getActualMaximum(Calendar.DAY_OF_MONTH)
        val after = days - day
        // Same rules as BudgetPace in the app: bills are set aside, the rest is
        // spread evenly over the month.
        val target = (billsPaid + (budget - billsPaid - billsDue) * day / days).coerceAtLeast(0.0)
        val pace = when {
            left < 0 -> Pace.OVER
            spent <= target + 0.005 -> Pace.ON
            else -> Pace.AHEAD
        }
        val perDay = "${usd((left - billsDue).coerceAtLeast(0.0) / after.coerceAtLeast(1))}/day"
        val daysText = "$after ${if (after == 1) "day" else "days"}"
        val tag = when (pace) {
            Pace.ON -> "On pace"
            Pace.AHEAD -> "Over pace"
            Pace.OVER -> "Over budget"
        }
        val sub = when {
            after == 0 -> "Last day"
            pace == Pace.OVER -> "$daysText to go"
            billsDue > 0 -> "$perDay after bills"
            else -> "$perDay · $daysText"
        }
        val used = "${usd(spent)} of ${usd(budget)}"
        val big = usd(abs(left))
        val label = if (pace == Pace.OVER) "Over for $monthName" else "Left for $monthName"

        return WidgetFace("$label: $big. $tag. $sub. $used spent.", "expensy://home") {
            val tone = when (pace) {
                Pace.ON -> Palette.violet
                Pace.AHEAD -> Palette.amber
                Pace.OVER -> Palette.coral
            }
            val colored = look == WidgetLook.COLOR
            val ink = if (colored) Palette.onFill(tone) else Palette.ink
            val soft = if (colored) Palette.alpha(ink, 0.84f) else look.soft
            val fill = if (colored) ink else if (pace == Pace.ON) Palette.violetInk else tone
            val track = if (colored) Palette.alpha(Palette.ground, 0.28f) else look.track
            val marker = if (colored && pace != Pace.ON) Color.WHITE else Palette.lime
            val pillFill = when {
                pace == Pace.ON -> Palette.lime
                colored -> Color.WHITE
                else -> tone
            }
            val fraction = (spent / budget).toFloat()
            val mark = if (pace == Pace.OVER) null else (target / budget).toFloat().coerceAtMost(1f)

            block(if (colored) tone else look.card)

            if (h < 110f) {
                // One row tall: the figure and the bar.
                val pad = min(18f, h * 0.2f)
                val barY = h - pad - 5f
                val room = barY - 9f - pad
                val cy = pad + room / 2
                var width = w - pad * 2
                if (w >= 220f) {
                    val short = if (pace == Pace.ON && after > 0) perDay else tag
                    width -= pill(short, w - pad, cy, pillFill) + 10f
                }
                val word = if (pace == Pace.OVER) "over" else "left"
                val wordWidth = if (w >= 160f) measure(word, 13f, 600) + 7f else 0f
                val drawn = text(
                    big, pad, cy, min(30f, room), 800, ink, width - wordWidth, 12f,
                )
                if (wordWidth > 0f) text(word, pad + drawn + 7f, cy + 3f, 13f, 600, soft)
                bar(pad, barY, w - pad * 2, fraction, fill, track, mark, marker, 8f)
                return@WidgetFace
            }

            val pad = min(20f, h * 0.13f)
            val inner = w - pad * 2
            val topY = pad + 10f
            val bottomY = h - pad - 7f
            val barY = bottomY - 22f
            if (w >= 230f) {
                val tagWidth = pill(tag, w - pad, topY, pillFill)
                text(label, pad, topY, 14f, 600, soft, inner - tagWidth - 8f, 11f)
                val usedWidth = text(
                    used, w - pad, bottomY, 13f, 600, soft, inner * 0.55f, 10f, alignEnd = true,
                )
                text(sub, pad, bottomY, 13f, 600, soft, inner - usedWidth - 8f, 10f)
            } else {
                // Narrow: the state word takes the label's place.
                text(if (pace == Pace.ON) label else tag, pad, topY, 14f, 600, soft, inner, 11f)
                text(sub, pad, bottomY, 13f, 600, soft, inner, 10f)
            }
            val from = topY + 12f
            val room = barY - 9f - from
            text(
                big, pad, from + room / 2, (room * 0.95f).coerceIn(22f, 60f),
                800, ink, inner, 16f,
            )
            bar(pad, barY, inner, fraction, fill, track, mark, marker)
        }
    }

    private companion object {
        /// Accepts plain numbers and the "$2,200" text older versions saved.
        fun amount(raw: String?): Double =
            raw?.replace(Regex("[^0-9.]"), "")?.toDoubleOrNull() ?: 0.0

        fun usd(value: Double): String =
            NumberFormat.getCurrencyInstance(Locale.US)
                .apply { maximumFractionDigits = 0 }
                .format(value)
    }
}
