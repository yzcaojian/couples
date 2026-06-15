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

import '../session/session_controller.dart';

import '../widget/widget_bridge.dart';



class WidgetConfigPage extends ConsumerStatefulWidget {

  const WidgetConfigPage({super.key});



  @override

  ConsumerState<WidgetConfigPage> createState() => _WidgetConfigPageState();

}



class _WidgetConfigPageState extends ConsumerState<WidgetConfigPage> {

  WidgetConfig? _draft;

  bool _saving = false;



  @override

  Widget build(BuildContext context) {

    final session = ref.watch(sessionProvider).valueOrNull;

    final catalog = session?.catalog;

    final palette = ref.watch(appPaletteProvider);

    _draft ??= session?.user?.widgetConfig;



    if (catalog == null || _draft == null) {
      return Scaffold(
        body: AppLoadingBody(palette: ref.watch(appPaletteProvider)),
      );
    }



    final selectable = catalog.interactions.where((i) {

      if (!i.requiresIntimate) return true;

      return session!.user!.intimateAvailable;

    }).toList();



    return Scaffold(

      appBar: AppBar(title: const Text('小组件配置')),

      body: ListView(

        padding: const EdgeInsets.all(16),

        children: [

          Text(

            '把最常用的互动放到桌面，点一下就能发给 TA',

            style: TextStyle(color: palette.textSecondary),

          ),

          const SizedBox(height: 16),

          _PreviewCard(
            palette: palette,
            title: '小尺寸预览',
            child: _SmallWidgetPreview(config: _draft!, catalog: catalog, palette: palette),
          ),
          const SizedBox(height: 12),
          _PreviewCard(
            palette: palette,
            title: '中尺寸预览',
            child: _MediumWidgetPreview(config: _draft!, catalog: catalog, palette: palette),
          ),

          const SizedBox(height: 20),

          Text('小 Widget 默认互动', style: TextStyle(fontWeight: FontWeight.bold, color: palette.textPrimary)),

          const SizedBox(height: 8),

          _InteractionPicker(

            items: selectable,

            selected: _draft!.smallCode,

            onPick: (code) => setState(() => _draft = _draft!.copyWith(smallCode: code)),

          ),

          const SizedBox(height: 20),

          Text('中 Widget 四个格', style: TextStyle(fontWeight: FontWeight.bold, color: palette.textPrimary)),

          const SizedBox(height: 8),

          for (var i = 0; i < 4; i++) ...[

            Text('第 ${i + 1} 格', style: TextStyle(color: palette.textSecondary, fontSize: 12)),

            const SizedBox(height: 4),

            _InteractionPicker(

              items: selectable,

              selected: _draft!.mediumCodes[i],

              onPick: (code) {

                final codes = List<String>.from(_draft!.mediumCodes);

                codes[i] = code;

                setState(() => _draft = _draft!.copyWith(mediumCodes: codes));

              },

            ),

            const SizedBox(height: 12),

          ],

          const SizedBox(height: 8),

          FilledButton(

            onPressed: _saving ? null : () => _save(session!.user!),

            child: Text(_saving ? '保存中…' : '保存并刷新 Widget'),

          ),

          const SizedBox(height: 12),

          OutlinedButton(

            onPressed: () async {

              await WidgetBridge.markWidgetAdded(true);

              await ref.read(userRepositoryProvider).markWidgetAdded(true);

              if (mounted) {

                ScaffoldMessenger.of(context).showSnackBar(

                  const SnackBar(content: Text('请在系统桌面长按 → 添加小组件 → 选择「情侣互动」')),

                );

              }

            },

            child: const Text('我已添加到桌面'),

          ),

        ],

      ),

    );

  }



  Future<void> _save(UserMe user) async {

    setState(() => _saving = true);

    try {

      final saved = await guardApi(() => ref.read(userRepositoryProvider).updateWidgetConfig(_draft!));

      await ref.read(sessionProvider.notifier).updateWidgetConfig(saved);

      final session = ref.read(sessionProvider).valueOrNull;

      if (session != null) {

        await WidgetBridge.syncFromSession(

          user: user.copyWith(widgetConfig: saved),

          catalog: session.catalog!,

          accessToken: session.accessToken!,

        );

      }

      if (mounted) {

        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Widget 配置已保存')));

        context.pop();

      }

    } on ApiException catch (e) {

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));

    } finally {

      if (mounted) setState(() => _saving = false);

    }

  }

}



class SettingsPage extends ConsumerWidget {

  const SettingsPage({super.key});



  @override

  Widget build(BuildContext context, WidgetRef ref) {

    final session = ref.watch(sessionProvider).valueOrNull;

    final user = session?.user;

    final palette = ref.watch(appPaletteProvider);



    if (user == null) {
      return Scaffold(body: AppLoadingBody(palette: palette));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppUi.contentPadding, 8, AppUi.contentPadding, 4),
            child: AppHintRow(
              palette: palette,
              text: '互动反馈与桌面小组件',
            ),
          ),

          SwitchListTile(

            title: const Text('震动反馈'),

            subtitle: Text('收到/发送互动时震动', style: TextStyle(color: palette.textSecondary, fontSize: 12)),

            value: user.settings.hapticEnabled,

            onChanged: (v) => _updateSettings(ref, user.settings.copyWith(hapticEnabled: v)),

          ),

          SwitchListTile(

            title: const Text('音效'),

            subtitle: Text('播放互动提示音（无音频文件时用系统音）', style: TextStyle(color: palette.textSecondary, fontSize: 12)),

            value: user.settings.soundEnabled,

            onChanged: (v) => _updateSettings(ref, user.settings.copyWith(soundEnabled: v)),

          ),

          ListTile(

            title: const Text('小组件配置'),

            subtitle: const Text('自定义桌面小/中组件互动'),

            trailing: const Icon(Icons.chevron_right),

            onTap: () => context.push('/settings/widget'),

          ),

          ListTile(
            title: const Text('主题色系'),
            subtitle: const Text('切换粉/红/蓝/绿/紫'),
            trailing: const Icon(Icons.palette_outlined),
            onTap: () => showThemePickerSheet(context),
          ),
        ],
      ),
    );

  }



  Future<void> _updateSettings(WidgetRef ref, UserSettings settings) async {

    try {

      final saved = await guardApi(() => ref.read(userRepositoryProvider).updateSettings(settings));

      await ref.read(sessionProvider.notifier).updateSettings(saved);

    } catch (_) {}

  }

}



class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.palette,
    required this.title,
    required this.child,
  });

  final AppColorPalette palette;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionTitle(palette: palette, title: title),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}



class _SmallWidgetPreview extends StatelessWidget {

  const _SmallWidgetPreview({

    required this.config,

    required this.catalog,

    required this.palette,

  });



  final WidgetConfig config;

  final InteractionCatalog catalog;

  final AppColorPalette palette;



  @override

  Widget build(BuildContext context) {

    final item = catalog.find(config.smallCode);

    return Container(

      width: 140,

      height: 140,

      decoration: BoxDecoration(

        color: palette.accentLight,

        borderRadius: BorderRadius.circular(20),

        border: Border.all(color: palette.accent.withValues(alpha: 0.3)),

      ),

      child: Column(

        mainAxisAlignment: MainAxisAlignment.center,

        children: [

          const Text('💕', style: TextStyle(fontSize: 28)),

          const SizedBox(height: 8),

          Text(item?.name ?? '想你了', style: TextStyle(fontWeight: FontWeight.bold, color: palette.textPrimary)),

          Text('点我发送', style: TextStyle(fontSize: 11, color: palette.textSecondary)),

        ],

      ),

    );

  }

}



class _MediumWidgetPreview extends StatelessWidget {

  const _MediumWidgetPreview({

    required this.config,

    required this.catalog,

    required this.palette,

  });



  final WidgetConfig config;

  final InteractionCatalog catalog;

  final AppColorPalette palette;



  @override

  Widget build(BuildContext context) {

    return Container(

      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(

        color: palette.background,

        borderRadius: BorderRadius.circular(16),

        border: Border.all(color: palette.accent.withValues(alpha: 0.25)),

      ),

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Text('发给 TA ♥', style: TextStyle(fontWeight: FontWeight.bold, color: palette.textPrimary)),

          const SizedBox(height: 8),

          GridView.count(

            shrinkWrap: true,

            crossAxisCount: 2,

            mainAxisSpacing: 8,

            crossAxisSpacing: 8,

            childAspectRatio: 2.2,

            physics: const NeverScrollableScrollPhysics(),

            children: [

              for (final code in config.mediumCodes)

                Container(

                  alignment: Alignment.center,

                  decoration: BoxDecoration(

                    color: palette.card,

                    borderRadius: BorderRadius.circular(12),

                  ),

                  child: Text(catalog.find(code)?.name ?? code),

                ),

            ],

          ),

        ],

      ),

    );

  }

}



class _InteractionPicker extends StatelessWidget {

  const _InteractionPicker({

    required this.items,

    required this.selected,

    required this.onPick,

  });



  final List<InteractionItem> items;

  final String selected;

  final ValueChanged<String> onPick;



  @override

  Widget build(BuildContext context) {

    return Wrap(

      spacing: 8,

      runSpacing: 8,

      children: [

        for (final item in items)

          ChoiceChip(

            label: Text(item.name),

            selected: item.code == selected,

            onSelected: (_) => onPick(item.code),

          ),

      ],

    );

  }

}

