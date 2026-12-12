import 'package:home_widget/home_widget.dart';

import '../../features/settings/domain/widget_appearance.dart';

/// Pushes each widget's look to the Android home screen.
///
/// Writes the `wcfg_<prefix>_look` key the Kotlin providers read, then asks
/// the affected provider to redraw.
class WidgetAppearanceService {
  WidgetAppearanceService._();

  /// Write one widget's look and redraw it.
  static Future<void> apply(WidgetType type, WidgetLook look) async {
    await _write(type, look);
    await HomeWidget.updateWidget(androidName: type.providerName);
  }

  /// Write every widget's look and redraw all of them. Use on launch so the
  /// widgets reflect saved settings even after a reinstall/clear.
  static Future<void> applyAll(Map<WidgetType, WidgetLook> all) async {
    for (final entry in all.entries) {
      await _write(entry.key, entry.value);
    }
    await Future.wait([
      for (final type in all.keys)
        HomeWidget.updateWidget(androidName: type.providerName),
    ]);
  }

  static Future<void> _write(WidgetType type, WidgetLook look) =>
      HomeWidget.saveWidgetData<String>('wcfg_${type.prefix}_look', look.name);
}
