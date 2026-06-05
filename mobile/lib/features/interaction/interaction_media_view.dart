import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../core/theme/app_color_palette.dart';
import 'interaction_animation_view.dart';
import 'interaction_assets.dart';

/// 优先 Lottie 本地资源，缺失或加载失败时回退 Flutter 手绘动效
class InteractionMediaView extends StatelessWidget {
  const InteractionMediaView({
    super.key,
    required this.interactionCode,
    required this.palette,
    this.size = 220,
    this.repeat = true,
  });

  final String interactionCode;
  final AppColorPalette palette;
  final double size;
  final bool repeat;

  @override
  Widget build(BuildContext context) {
    if (!InteractionAssets.hasBundledAssets(interactionCode)) {
      return InteractionAnimationView(
        interactionCode: interactionCode,
        palette: palette,
        size: size,
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Lottie.asset(
        InteractionAssets.lottieAsset(interactionCode),
        width: size,
        height: size,
        fit: BoxFit.contain,
        repeat: repeat,
        errorBuilder: (_, __, ___) => InteractionAnimationView(
          interactionCode: interactionCode,
          palette: palette,
          size: size,
        ),
      ),
    );
  }
}
