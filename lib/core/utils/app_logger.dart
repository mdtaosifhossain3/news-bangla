import 'package:flutter/foundation.dart';

/// Central logging point; silent in release builds.
abstract final class AppLogger {
  static void info(String message) {
    if (kDebugMode) debugPrint('[Khobor] $message');
  }

  static void error(String message, [Object? error, StackTrace? stack]) {
    if (!kDebugMode) return;
    debugPrint('[Khobor][ERROR] $message${error != null ? ' — $error' : ''}');
    if (stack != null) debugPrint(stack.toString());
  }
}
