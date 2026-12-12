/// The Android home-screen widgets, each with its own look.
enum WidgetType {
  budget('budget', 'BudgetWidgetProvider', 'Budget', '4×2 and smaller'),
  quickAdd('quick', 'QuickAddWidgetProvider', 'Add expense', '2×2 to 1×1'),
  goal('goal', 'GoalWidgetProvider', 'Goal', '2×2 and smaller'),
  recent('recent', 'RecentTxWidgetProvider', 'Latest', '4×2 and up');

  const WidgetType(this.prefix, this.providerName, this.label, this.sizes);

  /// Key prefix shared with the Kotlin providers (e.g. `wcfg_quick_look`).
  final String prefix;

  /// Kotlin AppWidgetProvider class simple name (for `updateWidget`).
  final String providerName;
  final String label;
  final String sizes;

  /// Latest is a list, so it starts on the dark card the app uses for lists;
  /// the others start as color blocks. Must match the Kotlin defaults.
  WidgetLook get defaultLook =>
      this == WidgetType.recent ? WidgetLook.dark : WidgetLook.color;
}

/// How a widget is painted. The names are the values the Kotlin side reads.
enum WidgetLook {
  color('Color'),
  dark('Dark'),
  glass('See-through');

  const WidgetLook(this.label);
  final String label;

  /// Reads a saved look. Before 1.10 this was `background|opacity|color mode`;
  /// a transparent background carries over as [glass], a chosen dark one as
  /// [dark], and anything else takes the widget's default.
  static WidgetLook decode(String? raw, WidgetType type) {
    if (raw == null) return type.defaultLook;
    for (final look in values) {
      if (look.name == raw) return look;
    }
    if (raw.startsWith('transparent|')) return glass;
    if (raw.endsWith('|dark')) return dark;
    return type.defaultLook;
  }
}
