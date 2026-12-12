package com.relmarzouki.expensy

import android.content.SharedPreferences
import kotlin.math.min

/// The lime add button. Opens Add expense.
class QuickAddWidgetProvider : BlockWidgetProvider("quick") {

    override fun face(data: SharedPreferences, look: WidgetLook): WidgetFace =
        WidgetFace("Add expense", "expensy://add") {
            val colored = look == WidgetLook.COLOR
            val ink = if (colored) Palette.ground else Palette.ink
            val accent = if (colored) Palette.ground else Palette.lime
            block(if (colored) Palette.lime else look.card)

            if (w >= 110f && h >= 110f) {
                val pad = min(18f, h * 0.13f)
                val tile = min(48f, h * 0.34f)
                block(accent, pad, pad, tile, tile, tile / 3)
                plus(
                    pad + tile / 2, pad + tile / 2, tile * 0.52f,
                    if (colored) Palette.lime else Palette.ground,
                )
                text("Add", pad, h - pad - 34f, 20f, 800, ink, w - pad * 2, 13f)
                text("expense", pad, h - pad - 11f, 20f, 800, ink, w - pad * 2, 13f)
                return@WidgetFace
            }

            val label = measure("Expense", 15f, 800)
            if (w >= label + 60f) {
                val start = (w - label - 30f) / 2
                plus(start + 11f, h / 2, 22f, accent)
                text("Expense", start + 30f, h / 2, 15f, 800, ink)
            } else {
                plus(w / 2, h / 2, min(34f, min(w, h) * 0.5f), accent)
            }
        }
}
