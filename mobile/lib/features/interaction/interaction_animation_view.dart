import 'package:flutter/material.dart';

import '../../core/theme/app_color_palette.dart';

/// 按互动 code 展示治愈系手绘风动效（纯 Flutter，真机可跑）
class InteractionAnimationView extends StatefulWidget {
  const InteractionAnimationView({
    super.key,
    required this.interactionCode,
    required this.palette,
    this.size = 220,
  });

  final String interactionCode;
  final AppColorPalette palette;
  final double size;

  @override
  State<InteractionAnimationView> createState() => _InteractionAnimationViewState();
}

class _InteractionAnimationViewState extends State<InteractionAnimationView>
    with TickerProviderStateMixin {
  late final AnimationController _main;
  late final AnimationController _secondary;

  @override
  void initState() {
    super.initState();
    _main = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
      ..repeat();
    _secondary = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _main.dispose();
    _secondary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge([_main, _secondary]),
        builder: (context, _) => _buildAnimation(),
      ),
    );
  }

  Widget _buildAnimation() {
    return switch (widget.interactionCode) {
      'call' => _callAnimation(),
      'good_night' => _moonAnimation(),
      'good_morning' => _sunAnimation(),
      'poke' => _pokeAnimation(),
      'cheer_up' => _sparkleAnimation(),
      'hug' => _hugAnimation(),
      _ => _heartMergeAnimation(),
    };
  }

  Widget _heartMergeAnimation() {
    final t = _main.value;
    final left = Offset(-40 + 40 * Curves.easeOut.transform((t * 2).clamp(0, 1)), 0);
    final right = Offset(40 - 40 * Curves.easeOut.transform((t * 2).clamp(0, 1)), 0);
    final scale = 0.85 + 0.15 * Curves.elasticOut.transform(((t - 0.35) * 2).clamp(0, 1));

    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.translate(
          offset: left,
          child: Transform.scale(
            scale: scale,
            child: Text('💕', style: TextStyle(fontSize: widget.size * 0.28, color: widget.palette.accent)),
          ),
        ),
        Transform.translate(
          offset: right,
          child: Transform.scale(
            scale: scale,
            child: Text('💕', style: TextStyle(fontSize: widget.size * 0.28, color: widget.palette.accent)),
          ),
        ),
        if (t > 0.4)
          Transform.scale(
            scale: scale * 1.2,
            child: Text('💗', style: TextStyle(fontSize: widget.size * 0.34)),
          ),
      ],
    );
  }

  Widget _callAnimation() {
    final bounce = Curves.elasticOut.transform(_secondary.value);
    return Stack(
      alignment: Alignment.center,
      children: [
        for (var i = 1; i <= 3; i++)
          Container(
            width: widget.size * (0.35 + i * 0.12 * _main.value),
            height: widget.size * (0.35 + i * 0.12 * _main.value),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: widget.palette.accent.withValues(alpha: 0.35 - i * 0.08)),
            ),
          ),
        Transform.translate(
          offset: Offset(0, -12 * bounce),
          child: Text('📞', style: TextStyle(fontSize: widget.size * 0.36)),
        ),
      ],
    );
  }

  Widget _moonAnimation() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(
          opacity: 0.4 + 0.6 * _secondary.value,
          child: Text('✨', style: TextStyle(fontSize: widget.size * 0.14)),
        ),
        Transform.rotate(
          angle: _main.value * 0.2 - 0.1,
          child: Text('🌙', style: TextStyle(fontSize: widget.size * 0.38)),
        ),
        Positioned(
          bottom: widget.size * 0.15,
          child: Opacity(
            opacity: _secondary.value,
            child: Text('💤', style: TextStyle(fontSize: widget.size * 0.16)),
          ),
        ),
      ],
    );
  }

  Widget _sunAnimation() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: widget.size * (0.5 + 0.08 * _secondary.value),
          height: widget.size * (0.5 + 0.08 * _secondary.value),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.palette.accentLight.withValues(alpha: 0.55),
          ),
        ),
        Text('🌤️', style: TextStyle(fontSize: widget.size * 0.36)),
      ],
    );
  }

  Widget _pokeAnimation() {
    final tap = (_main.value * 4).floor() % 2 == 0;
    return Stack(
      alignment: Alignment.center,
      children: [
        if (tap)
          Container(
            width: widget.size * 0.55,
            height: widget.size * 0.55,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.palette.accent.withValues(alpha: 0.15),
            ),
          ),
        Transform.scale(
          scale: tap ? 0.92 : 1.0,
          child: Text('👆', style: TextStyle(fontSize: widget.size * 0.34)),
        ),
      ],
    );
  }

  Widget _sparkleAnimation() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.rotate(angle: _main.value * 6.28, child: Text('✨', style: TextStyle(fontSize: widget.size * 0.2))),
        Text('💪', style: TextStyle(fontSize: widget.size * 0.36)),
      ],
    );
  }

  Widget _hugAnimation() {
    final squeeze = 1 - 0.08 * _secondary.value;
    return Transform.scale(
      scaleX: squeeze,
      scaleY: 1 + 0.06 * _secondary.value,
      child: Text('🤗', style: TextStyle(fontSize: widget.size * 0.38)),
    );
  }
}

/// 发送成功时的 brief 反馈动画
class SendBurstOverlay extends StatefulWidget {
  const SendBurstOverlay({super.key, required this.emoji, required this.onDone});

  final String emoji;
  final VoidCallback onDone;

  @override
  State<SendBurstOverlay> createState() => _SendBurstOverlayState();
}

class _SendBurstOverlayState extends State<SendBurstOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..forward()
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone();
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = Curves.easeOut.transform(_controller.value);
          return Opacity(
            opacity: 1 - t,
            child: Transform.scale(
              scale: 0.6 + t * 0.8,
              child: Text(widget.emoji, style: const TextStyle(fontSize: 72)),
            ),
          );
        },
      ),
    );
  }
}
