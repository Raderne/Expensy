import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets_home/widget_appearance_service.dart';
import '../data/settings_store.dart';
import '../domain/widget_appearance.dart';

/// Holds each widget's look, seeded synchronously from storage.
/// Every change is persisted and pushed to the matching Android widget.
final widgetAppearanceProvider =
    NotifierProvider<WidgetAppearanceController, Map<WidgetType, WidgetLook>>(
      WidgetAppearanceController.new,
    );

class WidgetAppearanceController extends Notifier<Map<WidgetType, WidgetLook>> {
  String _key(WidgetType t) => 'widget_appearance_${t.name}';

  @override
  Map<WidgetType, WidgetLook> build() {
    final store = ref.watch(settingsStoreProvider);
    return {
      for (final t in WidgetType.values)
        t: WidgetLook.decode(store.getString(_key(t)), t),
    };
  }

  Future<void> set(WidgetType type, WidgetLook look) async {
    state = {...state, type: look};
    await ref.read(settingsStoreProvider).setString(_key(type), look.name);
    await WidgetAppearanceService.apply(type, look);
  }
}
