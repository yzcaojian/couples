import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_ui.dart';
import '../../core/theme/theme_controller.dart';
import '../../data/models/app_models.dart';
import '../../data/repositories/app_repositories.dart';
import '../../features/interaction/interaction_emojis.dart';
import '../../features/interaction/interaction_media_view.dart';
import '../../features/interaction/interaction_sound.dart';
import '../../features/session/session_controller.dart';

class ReceivePage extends ConsumerStatefulWidget {
  const ReceivePage({super.key, required this.payload});

  final ReceivePayload payload;

  @override
  ConsumerState<ReceivePage> createState() => _ReceivePageState();
}

class _ReceivePageState extends ConsumerState<ReceivePage> {
  bool _ackReady = false;
  bool _markedRead = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _playExperience());
  }

  @override
  void dispose() {
    unawaited(_markReadIfNeeded());
    super.dispose();
  }

  Future<void> _markReadIfNeeded() async {
    if (_markedRead) return;
    _markedRead = true;
    try {
      await guardApi(
        () => ref.read(interactionRepositoryProvider).markRead([widget.payload.eventId]),
      );
    } catch (_) {}
  }

  Future<void> _playExperience() async {
    final user = ref.read(sessionProvider).valueOrNull?.user;
    final settings = user?.settings ?? const UserSettings();

    await InteractionPlayback.playReceive(
      interactionCode: widget.payload.interactionCode,
      hapticPattern: widget.payload.hapticPattern,
      hapticEnabled: settings.hapticEnabled,
      soundEnabled: settings.soundEnabled,
      soundVolume: settings.soundVolume,
    );

    if (mounted) setState(() => _ackReady = true);
  }

  @override
  Widget build(BuildContext context) {
    final palette = ref.watch(appPaletteProvider);
    final burst = widget.payload.burstCount > 1;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) unawaited(_markReadIfNeeded());
      },
      child: Scaffold(
      backgroundColor: palette.accentLight,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppUi.pagePadding),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _ackReady ? () => _close(context, ref) : null,
                  style: TextButton.styleFrom(foregroundColor: palette.textSecondary),
                  child: const Text('跳过'),
                ),
              ),
              const Spacer(),
              InteractionMediaView(
                interactionCode: widget.payload.interactionCode,
                palette: palette,
              ),
              const SizedBox(height: 20),
              Text(
                burst
                    ? '${widget.payload.name} ×${widget.payload.burstCount}'
                    : widget.payload.name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                  height: 1.2,
                ),
              ),
              if (burst) ...[
                const SizedBox(height: 8),
                Text(
                  emojiForInteraction(widget.payload.interactionCode),
                  style: const TextStyle(fontSize: 48, height: 1),
                ),
              ],
              const SizedBox(height: 16),
              AppQuoteBubble(text: widget.payload.copyText, palette: palette),
              const SizedBox(height: 12),
              Text(
                '来自 ${widget.payload.senderNickname}',
                style: TextStyle(fontSize: 14, color: palette.textSecondary),
              ),
              const Spacer(),
              FilledButton(
                onPressed: _ackReady ? () => _close(context, ref) : null,
                child: Text(_ackReady ? '收到啦' : '播放中…'),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Future<void> _close(BuildContext context, WidgetRef ref) async {
    await _markReadIfNeeded();
    if (context.mounted) context.pop();
  }
}
