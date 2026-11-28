import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Safe tactile feedback wrapper for mobile platforms.
abstract final class HapticHelper {
  static bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static void light() {
    if (!_isMobile) return;
    HapticFeedback.lightImpact().catchError((_) {});
  }

  static void selection() {
    if (!_isMobile) return;
    HapticFeedback.selectionClick().catchError((_) {});
  }

  static void medium() {
    if (!_isMobile) return;
    HapticFeedback.mediumImpact().catchError((_) {});
  }
}
