package com.relmarzouki.expensy

import android.content.SharedPreferences
import kotlin.math.min

/// One savings goal in its own color: the one furthest from done, the same
/// goal Home shows first. Opens Goals.
class GoalWidgetProvider : BlockWidgetProvider("goal") {

    override fun face(data: SharedPreferences, look: WidgetLook): WidgetFace {
        if (!signedIn(data)) {
            return emptyFace(
                "Sign in to Expensy", "Your goal shows up here.", "Open",
                "expensy://home", look,
            )
        }
        val name = data.getString("goal_name", "") ?: ""
        if (name.isEmpty()) {
            return emptyFace(
                "Start a goal", "Save for something you want.", "New goal",
                "expensy://goals", look,
            )
        }
        val pct = data.getString("goal_pct", "0")?.toIntOrNull() ?: 0
        val togo = data.getString("goal_left", "") ?: ""
        val glyph = data.getString("goal_icon", "")?.toIntOrNull()
        val color = Palette.parse(data.getString("goal_color", null), Palette.violet)

        return WidgetFace("$name, $pct percent saved. $togo", "expensy://goals") {
            val colored = look == WidgetLook.COLOR
            val ink = if (colored) Palette.onFill(color) else Palette.ink
            val accent = if (colored) ink else Palette.onDark(color)
            val soft = if (colored) Palette.alpha(ink, 0.88f) else look.soft
            val track = if (colored) Palette.alpha(ink, 0.2f) else look.track
            block(if (colored) color else look.card)

            if (h < 110f) {
                val pad = min(18f, h * 0.2f)
                val barY = h - pad - 4f
                val cy = pad + (barY - 8f - pad) / 2
                val used = text("$pct%", w - pad, cy, 20f, 800, ink, alignEnd = true)
                text(name, pad, cy, 15f, 800, ink, w - pad * 2 - used - 8f, 11f)
                bar(pad, barY, w - pad * 2, pct / 100f, accent, track, height = 8f)
                return@WidgetFace
            }

            val pad = min(18f, h * 0.13f)
            val inner = w - pad * 2
            if (glyph != null) icon(glyph, pad + 13f, pad + 14f, 26f, accent)
            text("$pct%", w - pad, pad + 14f, 28f, 800, ink, inner - 34f, 16f, alignEnd = true)
            text(togo, pad, h - pad - 7f, 12f, 700, soft, inner, 10f)
            bar(pad, h - pad - 25f, inner, pct / 100f, accent, track, height = 8f)
            text(name, pad, h - pad - 45f, 15f, 800, ink, inner, 12f)
        }
    }
}
