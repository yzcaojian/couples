import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/page_visibility.dart';
import '../../core/router/app_router.dart';
import '../../data/repositories/app_repositories.dart';
import '../session/session_controller.dart';

/// 全局未读轮询：配对后任意页面都能收到，Web 切回标签页立即拉取
class UnreadPoller extends ConsumerStatefulWidget {
  const UnreadPoller({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UnreadPoller> createState() => _UnreadPollerState();
}

class _UnreadPollerState extends ConsumerState<UnreadPoller> with WidgetsBindingObserver {
  Timer? _timer;
  bool _busy = false;
  String? _lastShownEventId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    listenPageVisible(_poll);
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
    WidgetsBinding.instance.addPostFrameCallback((_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _poll();
  }

  Future<void> _poll() async {
    if (_busy || !mounted) return;

    final session = ref.read(sessionProvider).valueOrNull;
    if (session == null || !session.isPaired || session.catalog == null) return;

    final router = ref.read(appRouterProvider);
    if (router.state.uri.path == '/receive') return;

    _busy = true;
    try {
      final unread = await guardApi(
        () => ref.read(interactionRepositoryProvider).getUnread(session.catalog!),
      );
      if (unread.isEmpty || !mounted) return;

      // 显示最新一条（后端按时间升序，取 last）
      final latest = unread.last;
      if (latest.eventId == _lastShownEventId) return;

      final item = session.catalog!.find(latest.interactionCode);
      _lastShownEventId = latest.eventId;

      if (kDebugMode) {
        debugPrint('[Unread] show ${latest.interactionCode} ${latest.eventId}');
      }

      await router.push(
        '/receive',
        extra: ReceivePayload(
          eventId: latest.eventId,
          interactionCode: latest.interactionCode,
          name: latest.interactionName,
          copyText: latest.copyText,
          senderNickname: latest.senderNickname,
          hapticPattern: item?.hapticPattern ?? 'V-01',
          burstCount: latest.burstCount,
        ),
      );

      // 关闭接收页后允许再次弹出下一条
      _lastShownEventId = null;
    } catch (e) {
      if (kDebugMode) debugPrint('[Unread] poll error: $e');
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
