import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

/// 震动模式映射（对应 API catalog 的 hapticPattern）
class InteractionHaptics {
  static Future<void> play(String pattern, {bool enabled = true}) async {
    if (!enabled || kIsWeb) return;

    switch (pattern) {
      case 'V-05':
        await HapticFeedback.heavyImpact();
        await Future<void>.delayed(const Duration(milliseconds: 180));
        await HapticFeedback.heavyImpact();
        await Future<void>.delayed(const Duration(milliseconds: 180));
        await HapticFeedback.mediumImpact();
        if (await Vibration.hasVibrator()) {
          await Vibration.vibrate(pattern: [0, 120, 80, 120, 80, 200]);
        }
        break;
      case 'V-02':
        await HapticFeedback.mediumImpact();
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await HapticFeedback.mediumImpact();
        if (await Vibration.hasVibrator()) {
          await Vibration.vibrate(pattern: [0, 80, 60, 80]);
        }
        break;
      case 'V-01':
        await HapticFeedback.lightImpact();
        break;
      default:
        await HapticFeedback.selectionClick();
    }
  }
}
