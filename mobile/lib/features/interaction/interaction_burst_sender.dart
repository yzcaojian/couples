import 'dart:async';

import 'interaction_emojis.dart';

/// 连点同一互动时合并为一次发送，并累计倍数（默认 600ms 窗口）
class InteractionBurstSender {
  InteractionBurstSender({
    required this.onFlush,
    this.debounce = const Duration(milliseconds: 600),
  });

  final Duration debounce;
  final Future<void> Function(String code, int count) onFlush;

  String? _code;
  int _count = 0;
  Timer? _timer;
  void Function(String emoji, int count)? _onTick;

  void bindPreview(void Function(String emoji, int count) onTick) {
    _onTick = onTick;
  }

  void tap(String code) {
    if (_code != null && _code != code) {
      unawaited(_flushNow());
    }
    _code = code;
    _count++;
    _onTick?.call(emojiForInteraction(code), _count);
    _timer?.cancel();
    _timer = Timer(debounce, _flushNow);
  }

  Future<void> dispose() async {
    _timer?.cancel();
    await _flushNow();
  }

  Future<void> _flushNow() async {
    _timer?.cancel();
    _timer = null;
    if (_code == null || _count == 0) return;
    final code = _code!;
    final count = _count;
    _code = null;
    _count = 0;
    await onFlush(code, count);
  }
}
