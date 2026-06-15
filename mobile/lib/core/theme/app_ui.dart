import 'package:flutter/material.dart';

import 'app_color_palette.dart';

/// Shared layout and surface tokens for the couples app UI.
abstract final class AppUi {
  static const radiusSm = 12.0;
  static const radiusMd = 16.0;
  static const pagePadding = 24.0;
  static const contentPadding = 16.0;
}

/// Flat bordered surface — no elevation shadow (impeccable product register).
class AppSurface extends StatelessWidget {
  const AppSurface({
    super.key,
    required this.palette,
    required this.child,
    this.padding = const EdgeInsets.all(AppUi.contentPadding),
    this.accentBorder = false,
    this.background,
  });

  final AppColorPalette palette;
  final Widget child;
  final EdgeInsets padding;
  final bool accentBorder;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background ?? palette.card,
        borderRadius: BorderRadius.circular(AppUi.radiusMd),
        border: Border.all(
          color: accentBorder
              ? palette.accent.withValues(alpha: 0.22)
              : palette.textSecondary.withValues(alpha: 0.12),
        ),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class AppSectionTitle extends StatelessWidget {
  const AppSectionTitle({
    super.key,
    required this.title,
    required this.palette,
    this.subtitle,
  });

  final String title;
  final AppColorPalette palette;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: palette.textPrimary,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: TextStyle(fontSize: 13, color: palette.textSecondary, height: 1.35),
          ),
        ],
      ],
    );
  }
}

class AppCategoryHeader extends StatelessWidget {
  const AppCategoryHeader({super.key, required this.label, required this.palette});

  final String label;
  final AppColorPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: palette.textPrimary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Divider(
            height: 1,
            thickness: 1,
            color: palette.textSecondary.withValues(alpha: 0.2),
          ),
        ),
      ],
    );
  }
}

class AppHintRow extends StatelessWidget {
  const AppHintRow({
    super.key,
    required this.text,
    required this.palette,
    this.icon = Icons.info_outline,
  });

  final String text;
  final AppColorPalette palette;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: palette.textSecondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: palette.textSecondary, height: 1.35),
          ),
        ),
      ],
    );
  }
}

/// Accent-tinted inline banner for secondary CTAs.
class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.palette,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.icon = Icons.chevron_right,
    this.leading = Icons.widgets_outlined,
  });

  final AppColorPalette palette;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final IconData icon;
  final IconData leading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.accent.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(AppUi.radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppUi.radiusSm),
        splashColor: palette.accent.withValues(alpha: 0.12),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppUi.radiusSm),
            border: Border.all(color: palette.accent.withValues(alpha: 0.28)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(leading, size: 20, color: palette.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle, style: TextStyle(fontSize: 12, color: palette.textSecondary)),
                    ],
                  ),
                ),
                Icon(icon, size: 20, color: palette.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppErrorText extends StatelessWidget {
  const AppErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(message, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13));
  }
}

class AppLoadingBody extends StatelessWidget {
  const AppLoadingBody({super.key, required this.palette});

  final AppColorPalette palette;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CircularProgressIndicator(color: palette.accent, strokeWidth: 2.5),
    );
  }
}

/// Receive-page quote bubble — shadow allowed on this committed moment screen.
class AppQuoteBubble extends StatelessWidget {
  const AppQuoteBubble({
    super.key,
    required this.text,
    required this.palette,
  });

  final String text;
  final AppColorPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppUi.radiusMd),
        boxShadow: [
          BoxShadow(
            color: palette.accent.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        '「 $text 」',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, height: 1.45, color: palette.textPrimary),
      ),
    );
  }
}

void showAppMenuSheet(
  BuildContext context, {
  required List<AppMenuItem> items,
}) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (items[i].destructive && i > 0) const Divider(height: 1),
            ListTile(
              leading: Icon(
                items[i].icon,
                color: items[i].destructive ? Theme.of(context).colorScheme.error : null,
              ),
              title: Text(
                items[i].label,
                style: items[i].destructive
                    ? TextStyle(color: Theme.of(context).colorScheme.error)
                    : null,
              ),
              subtitle: items[i].subtitle != null ? Text(items[i].subtitle!) : null,
              onTap: () {
                Navigator.pop(context);
                items[i].onTap();
              },
            ),
          ],
        ],
      ),
    ),
  );
}

class AppMenuItem {
  const AppMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final bool destructive;
}
