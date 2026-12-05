import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Android/iOS status bar styles. The app is dark-only, so status-bar icons
/// are always light.
abstract final class AppSystemOverlays {
  static const hero = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemStatusBarContrastEnforced: false,
  );

  static SystemUiOverlayStyle background(BuildContext context) => hero;
}
