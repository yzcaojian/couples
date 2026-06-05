import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/receive/unread_poller.dart';
import 'features/session/session_controller.dart';
import 'features/widget/widget_bridge.dart';

class CouplesApp extends ConsumerStatefulWidget {
  const CouplesApp({super.key});

  @override
  ConsumerState<CouplesApp> createState() => _CouplesAppState();
}

class _CouplesAppState extends ConsumerState<CouplesApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetBridge.initialize(
        onDeepLink: _handleDeepLink,
        onQuickSend: _handleQuickSend,
      );
    });
  }

  Future<void> _handleDeepLink(Uri uri) async {
    final router = ref.read(appRouterProvider);
    final route = deepLinkRoute(uri);
    if (route != null) {
      router.go(route);
      return;
    }
    final code = deepLinkInteractionCode(uri);
    if (code != null) {
      await _handleQuickSend(code);
    }
  }

  Future<void> _handleQuickSend(String code) async {
    final session = ref.read(sessionProvider).valueOrNull;
    if (session == null || !session.isPaired) {
      ref.read(appRouterProvider).go('/pair');
      return;
    }
    try {
      await ref.read(sessionProvider.notifier).sendInteraction(code, source: 'widget');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final palette = ref.watch(appPaletteProvider);
    return MaterialApp.router(
      title: '情侣互动',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.fromPalette(palette),
      routerConfig: router,
      builder: (context, child) => UnreadPoller(child: child ?? const SizedBox.shrink()),
    );
  }
}
