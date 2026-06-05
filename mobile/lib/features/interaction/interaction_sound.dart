import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'interaction_assets.dart';
import 'interaction_haptics.dart';

/// 互动音效：优先播放 assets，缺失则系统提示音
class InteractionSound {
  InteractionSound._();

  static final _player = AudioPlayer()..setReleaseMode(ReleaseMode.stop);

  static Future<void> play(String interactionCode, {bool enabled = true, double volume = 0.8}) async {
    if (!enabled) return;

    final asset = _assetForCode(interactionCode);
    try {
      await _player.setVolume(volume.clamp(0, 1));
      await _player.play(AssetSource(asset));
    } catch (_) {
      await _playSystemFallback(interactionCode);
    }
  }

  static String _assetForCode(String code) {
    if (InteractionAssets.hasBundledAssets(code)) {
      return 'sounds/$code.wav';
    }
    return 'sounds/miss_you.wav';
  }

  static Future<void> _playSystemFallback(String code) async {
    if (code == 'call') {
      await SystemSound.play(SystemSoundType.alert);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await SystemSound.play(SystemSoundType.alert);
    } else {
      await SystemSound.play(SystemSoundType.click);
    }
  }

  static Future<void> dispose() => _player.dispose();
}

class InteractionPlayback {
  static Future<void> playReceive({
    required String interactionCode,
    required String hapticPattern,
    bool hapticEnabled = true,
    bool soundEnabled = true,
    double soundVolume = 0.8,
  }) async {
    await Future.wait([
      InteractionHaptics.play(hapticPattern, enabled: hapticEnabled),
      InteractionSound.play(interactionCode, enabled: soundEnabled, volume: soundVolume),
    ]);
  }
}
