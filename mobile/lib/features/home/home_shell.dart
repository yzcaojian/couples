import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_color_palette.dart';
import '../../core/theme/app_ui.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/theme/theme_picker.dart';
import '../../data/models/app_models.dart';
import '../../data/repositories/app_repositories.dart';
import '../interaction/interaction_burst_sender.dart';
import '../interaction/interaction_emojis.dart';
import '../interaction/interaction_animation_view.dart';
import '../interaction/interaction_haptics.dart';
import '../interaction/interaction_sound.dart';
import '../session/session_controller.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  String? _burstEmoji;
  int _burstCount = 1;
  late final InteractionBurstSender _burstSender;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _burstSender = InteractionBurstSender(onFlush: _flushSend);
    _burstSender.bindPreview((emoji, count) {
      if (!mounted) return;
      setState(() {
        _burstEmoji = emoji;
        _burstCount = count;
      });
    });
  }

  @override
  void dispose() {
    _burstSender.dispose();
    super.dispose();
  }

  Future<void> _flushSend(String code, int count) async {
    final session = ref.read(sessionProvider).valueOrNull;
    final catalog = session?.catalog;
    final settings = session?.user?.settings ?? const UserSettings();
    final item = catalog?.find(code);
    if (item == null) return;

    if (_sending) return;
    _sending = true;
    try {
      await guardApi(
        () => ref.read(interactionRepositoryProvider).send(
              interactionCode: code,
              burstCount: count,
            ),
      );
      await InteractionHaptics.play(item.hapticPattern, enabled: settings.hapticEnabled);
      await InteractionSound.play(item.code, enabled: settings.soundEnabled, volume: settings.soundVolume);

      if (!mounted) return;
      final partner = ref.read(sessionProvider).value?.user?.partner?.nickname ?? 'TA';
      final suffix = count > 1 ? ' ×$count' : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已发送「${item.name}」$suffix 给 $partner')),
      );
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      _sending = false;
      if (mounted) {
        setState(() {
          _burstEmoji = null;
          _burstCount = 1;
        });
      }
    }
  }

  void _tapInteraction(InteractionItem item, UserSettings settings, bool intimateAvailable) {
    if (item.requiresIntimate && !intimateAvailable) return;
    _burstSender.tap(item.code);
  }

  void _openMoreMenu(BuildContext context) {
    showAppMenuSheet(
      context,
      items: [
        AppMenuItem(
          icon: Icons.widgets_outlined,
          label: '桌面小组件',
          subtitle: '点一下桌面就能发「想你了」',
          onTap: () => context.push('/settings/widget'),
        ),
        AppMenuItem(
          icon: Icons.palette_outlined,
          label: '主题色系',
          onTap: () => showThemePickerSheet(context),
        ),
        AppMenuItem(
          icon: Icons.settings_outlined,
          label: '设置',
          onTap: () => context.push('/settings'),
        ),
        AppMenuItem(
          icon: Icons.logout,
          label: '退出登录',
          destructive: true,
          onTap: () => ref.read(sessionProvider.notifier).logout(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final user = session?.user;
    final catalog = session?.catalog;
    final palette = ref.watch(appPaletteProvider);

    if (user == null || catalog == null) {
      return Scaffold(
        backgroundColor: palette.background,
        body: AppLoadingBody(palette: palette),
      );
    }

    final partner = user.partner!;
    final grouped = <String, List<InteractionItem>>{};
    for (final item in catalog.interactions) {
      grouped.putIfAbsent(item.categoryId, () => []).add(item);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text.rich(
          TextSpan(
            style: TextStyle(color: palette.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
            children: [
              const TextSpan(text: '发给 '),
              TextSpan(text: partner.nickname, style: TextStyle(color: palette.accent)),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: '设置',
            onPressed: () => context.push('/settings'),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            tooltip: '更多',
            onPressed: () => _openMoreMenu(context),
          ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: palette.accent,
            onRefresh: () => ref.read(sessionProvider.notifier).refreshUser(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppUi.contentPadding, 8, AppUi.contentPadding, 24),
              children: [
                _PartnerCard(partner: partner, days: user.pair?.daysTogether ?? 1, palette: palette),
                if (!user.widgetAdded) ...[
                  const SizedBox(height: 16),
                  AppBanner(
                    palette: palette,
                    title: '添加桌面小组件',
                    subtitle: '桌面一键发送「想你了」',
                    onTap: () => context.push('/settings/widget'),
                  ),
                ],
                const SizedBox(height: 20),
                AppHintRow(
                  palette: palette,
                  icon: Icons.touch_app_outlined,
                  text: '连点同一表情可累计倍数发送',
                ),
                const SizedBox(height: 20),
                for (var i = 0; i < catalog.categories.length; i++)
                  if ((grouped[catalog.categories[i].id] ?? []).isNotEmpty) ...[
                    if (i > 0) const SizedBox(height: 8),
                    AppCategoryHeader(label: catalog.categories[i].name, palette: palette),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.84,
                      ),
                      itemCount: grouped[catalog.categories[i].id]!.length,
                      itemBuilder: (context, index) {
                        final item = grouped[catalog.categories[i].id]![index];
                        return _InteractionTile(
                          item: item,
                          palette: palette,
                          intimateAvailable: user.intimateAvailable,
                          onTap: () => _tapInteraction(item, user.settings, user.intimateAvailable),
                        );
                      },
                    ),
                  ],
              ],
            ),
          ),
          if (_burstEmoji != null)
            Center(
              child: SendBurstOverlay(
                emoji: _burstEmoji!,
                count: _burstCount,
                autoDismiss: false,
                onDone: () {},
              ),
            ),
        ],
      ),
    );
  }
}

class _PartnerCard extends StatelessWidget {
  const _PartnerCard({
    required this.partner,
    required this.days,
    required this.palette,
  });

  final PartnerSummary partner;
  final int days;
  final AppColorPalette palette;

  @override
  Widget build(BuildContext context) {
    final online = partner.online;

    return AppSurface(
      palette: palette,
      accentBorder: true,
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: online ? palette.accent : palette.textSecondary.withValues(alpha: 0.35),
                width: online ? 2 : 1,
              ),
            ),
            child: CircleAvatar(
              radius: 26,
              backgroundColor: palette.accentLight,
              child: Text(
                partner.nickname.isNotEmpty ? partner.nickname[0] : '?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: palette.textPrimary),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  partner.nickname,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _StatusDot(online: online, palette: palette),
                    const SizedBox(width: 6),
                    Text(
                      online ? '在线' : '离线',
                      style: TextStyle(fontSize: 13, color: palette.textSecondary),
                    ),
                    if (partner.presetStatusText != null) ...[
                      Text(' · ', style: TextStyle(color: palette.textSecondary.withValues(alpha: 0.6))),
                      Flexible(
                        child: Text(
                          partner.presetStatusText!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: palette.accent),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$days',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: palette.accent,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text('天', style: TextStyle(fontSize: 12, color: palette.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.online, required this.palette});

  final bool online;
  final AppColorPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: online ? palette.accent : palette.textSecondary.withValues(alpha: 0.45),
      ),
    );
  }
}

class _InteractionTile extends StatelessWidget {
  const _InteractionTile({
    required this.item,
    required this.palette,
    required this.intimateAvailable,
    required this.onTap,
  });

  final InteractionItem item;
  final AppColorPalette palette;
  final bool intimateAvailable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locked = item.requiresIntimate && !intimateAvailable;
    final emoji = locked ? '🔒' : emojiForInteraction(item.code);

    return Semantics(
      button: true,
      enabled: !locked,
      label: locked ? '${item.name}，需解锁' : item.name,
      child: Material(
        color: locked ? palette.background : palette.card,
        borderRadius: BorderRadius.circular(AppUi.radiusSm),
        child: InkWell(
          onTap: locked ? null : onTap,
          borderRadius: BorderRadius.circular(AppUi.radiusSm),
          splashColor: palette.accent.withValues(alpha: 0.12),
          highlightColor: palette.accent.withValues(alpha: 0.06),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppUi.radiusSm),
              border: Border.all(
                color: locked
                    ? palette.textSecondary.withValues(alpha: 0.15)
                    : palette.textSecondary.withValues(alpha: 0.12),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 28, height: 1.1)),
                  const SizedBox(height: 6),
                  Text(
                    item.name,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: locked ? palette.textSecondary : palette.textPrimary,
                    ),
                  ),
                  if (item.copyText.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.copyText,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10, height: 1.25, color: palette.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
