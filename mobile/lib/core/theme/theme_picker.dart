import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_color_palette.dart';
import 'theme_controller.dart';

class ThemePicker extends ConsumerWidget {
  const ThemePicker({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(themePaletteProvider).valueOrNull ?? ThemePaletteId.pink;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!compact)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '主题色系',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: ref.watch(appPaletteProvider).textSecondary,
              ),
            ),
          ),
        Wrap(
          spacing: compact ? 8 : 12,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final palette in AppColorPalettes.all)
              _PaletteChip(
                palette: palette,
                selected: palette.id == current,
                compact: compact,
                onTap: () => ref.read(themePaletteProvider.notifier).setPalette(palette.id),
              ),
          ],
        ),
      ],
    );
  }
}

class _PaletteChip extends StatelessWidget {
  const _PaletteChip({
    required this.palette,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final AppColorPalette palette;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(compact ? 20 : 24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 12, vertical: compact ? 6 : 8),
        decoration: BoxDecoration(
          color: palette.accentLight.withValues(alpha: selected ? 0.9 : 0.45),
          borderRadius: BorderRadius.circular(compact ? 20 : 24),
          border: Border.all(
            color: selected ? palette.accent : palette.accent.withValues(alpha: 0.25),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 16 : 18,
              height: compact ? 16 : 18,
              decoration: BoxDecoration(
                color: palette.accent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: palette.accent.withValues(alpha: 0.35),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
            if (!compact) ...[
              const SizedBox(width: 6),
              Text(
                palette.id.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: palette.textPrimary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

void showThemePickerSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => const SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: ThemePicker(),
      ),
    ),
  );
}
