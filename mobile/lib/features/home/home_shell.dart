import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_color_palette.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/theme/theme_picker.dart';
import '../../data/models/app_models.dart';
import '../../data/repositories/app_repositories.dart';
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

  @override
  Widget build(BuildContext context) {

    final session = ref.watch(sessionProvider).valueOrNull;

    final user = session?.user;

    final catalog = session?.catalog;

    final palette = ref.watch(appPaletteProvider);



    if (user == null || catalog == null) {

      return const Scaffold(body: Center(child: CircularProgressIndicator()));

    }



    final partner = user.partner!;

    final grouped = <String, List<InteractionItem>>{};

    for (final item in catalog.interactions) {

      grouped.putIfAbsent(item.categoryId, () => []).add(item);

    }



    return Scaffold(

      appBar: AppBar(

        title: const Text('主页'),

        actions: [

          IconButton(

            icon: const Icon(Icons.widgets_outlined),

            tooltip: '小组件',

            onPressed: () => context.push('/settings/widget'),

          ),

          IconButton(

            icon: const Icon(Icons.settings_outlined),

            tooltip: '设置',

            onPressed: () => context.push('/settings'),

          ),

          IconButton(

            icon: const Icon(Icons.palette_outlined),

            tooltip: '主题色系',

            onPressed: () => showThemePickerSheet(context),

          ),

          IconButton(

            icon: const Icon(Icons.logout),

            onPressed: () => ref.read(sessionProvider.notifier).logout(),

          ),

        ],

      ),

      body: Stack(

        children: [

          RefreshIndicator(

            onRefresh: () => ref.read(sessionProvider.notifier).refreshUser(),

            child: ListView(

              padding: const EdgeInsets.all(16),

              children: [

                if (!user.widgetAdded)

                  Card(

                    color: palette.accentLight.withValues(alpha: 0.55),

                    child: ListTile(

                      leading: Icon(Icons.widgets, color: palette.accent),

                      title: const Text('添加桌面小组件'),

                      subtitle: const Text('点一下桌面就能发「想你了」'),

                      trailing: const Icon(Icons.chevron_right),

                      onTap: () => context.push('/settings/widget'),

                    ),

                  ),

                if (!user.widgetAdded) const SizedBox(height: 12),

                _PartnerCard(partner: partner, days: user.pair?.daysTogether ?? 1, palette: palette),

                const SizedBox(height: 16),

                for (final category in catalog.categories) ...[

                  if ((grouped[category.id] ?? []).isNotEmpty) ...[

                    Text(

                      category.name,

                      style: TextStyle(

                        fontSize: 16,

                        fontWeight: FontWeight.bold,

                        color: palette.textPrimary,

                      ),

                    ),

                    const SizedBox(height: 8),

                    GridView.builder(

                      shrinkWrap: true,

                      physics: const NeverScrollableScrollPhysics(),

                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(

                        crossAxisCount: 3,

                        mainAxisSpacing: 10,

                        crossAxisSpacing: 10,

                        childAspectRatio: 0.82,

                      ),

                      itemCount: grouped[category.id]!.length,

                      itemBuilder: (context, index) {

                        final item = grouped[category.id]![index];

                        return _InteractionCard(

                          item: item,

                          palette: palette,

                          intimateAvailable: user.intimateAvailable,

                          onTap: () => _send(item, user.settings),

                        );

                      },

                    ),

                    const SizedBox(height: 16),

                  ],

                ],

              ],

            ),

          ),

          if (_burstEmoji != null)

            Center(

              child: SendBurstOverlay(

                emoji: _burstEmoji!,

                onDone: () => setState(() => _burstEmoji = null),

              ),

            ),

        ],

      ),

    );

  }



  Future<void> _send(InteractionItem item, UserSettings settings) async {

    try {

      await guardApi(

        () => ref.read(interactionRepositoryProvider).send(interactionCode: item.code),

      );

      await InteractionHaptics.play(item.hapticPattern, enabled: settings.hapticEnabled);

      await InteractionSound.play(item.code, enabled: settings.soundEnabled, volume: settings.soundVolume);

      if (!mounted) return;

      setState(() => _burstEmoji = _emojiFor(item.code));

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(content: Text('已发送「${item.name}」给 ${ref.read(sessionProvider).value?.user?.partner?.nickname ?? 'TA'}')),

      );

    } on ApiException catch (e) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));

    }

  }



  String _emojiFor(String code) => switch (code) {

        'call' => '📞',

        'good_night' => '🌙',

        'good_morning' => '🌤️',

        'poke' => '👆',

        'cheer_up' => '💪',

        'hug' => '🤗',

        _ => '💕',

      };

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

    return Card(

      child: Padding(

        padding: const EdgeInsets.all(16),

        child: Row(

          children: [

            CircleAvatar(

              radius: 28,

              backgroundColor: palette.accentLight,

              child: Text(

                partner.nickname.isNotEmpty ? partner.nickname[0] : '?',

                style: const TextStyle(fontSize: 22),

              ),

            ),

            const SizedBox(width: 16),

            Expanded(

              child: Column(

                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  Text(partner.nickname, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),

                  Text('在一起 $days 天', style: TextStyle(color: palette.textSecondary)),

                  if (partner.presetStatusText != null)

                    Text(partner.presetStatusText!, style: TextStyle(color: palette.accent)),

                ],

              ),

            ),

            Icon(Icons.favorite, color: partner.online ? palette.accent : palette.textSecondary),

          ],

        ),

      ),

    );

  }

}



class _InteractionCard extends StatelessWidget {

  const _InteractionCard({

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

    return InkWell(

      onTap: locked ? null : onTap,

      borderRadius: BorderRadius.circular(16),

      child: Card(

        color: locked ? palette.background : palette.card,

        child: Padding(

          padding: const EdgeInsets.all(10),

          child: Column(

            mainAxisAlignment: MainAxisAlignment.center,

            children: [

              Text(locked ? '🔒' : '💕', style: const TextStyle(fontSize: 28)),

              const SizedBox(height: 6),

              Text(

                item.name,

                textAlign: TextAlign.center,

                maxLines: 1,

                overflow: TextOverflow.ellipsis,

                style: TextStyle(

                  fontWeight: FontWeight.w600,

                  color: locked ? palette.textSecondary : palette.textPrimary,

                ),

              ),

              Text(

                item.copyText,

                textAlign: TextAlign.center,

                maxLines: 2,

                overflow: TextOverflow.ellipsis,

                style: TextStyle(fontSize: 10, color: palette.textSecondary),

              ),

            ],

          ),

        ),

      ),

    );

  }

}

