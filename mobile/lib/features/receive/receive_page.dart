import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';



import '../../core/router/app_router.dart';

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



  @override

  void initState() {

    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) => _playExperience());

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



    return Scaffold(

      backgroundColor: palette.accentLight,

      body: SafeArea(

        child: Padding(

          padding: const EdgeInsets.all(24),

          child: Column(

            children: [

              Align(

                alignment: Alignment.topRight,

                child: TextButton(

                  onPressed: _ackReady ? () => _close(context, ref) : null,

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

                widget.payload.burstCount > 1

                    ? '${widget.payload.name} ×${widget.payload.burstCount}'

                    : widget.payload.name,

                style: TextStyle(

                  fontSize: 28,

                  fontWeight: FontWeight.bold,

                  color: palette.textPrimary,

                ),

              ),

              if (widget.payload.burstCount > 1) ...[

                const SizedBox(height: 8),

                Text(

                  emojiForInteraction(widget.payload.interactionCode),

                  style: const TextStyle(fontSize: 48),

                ),

              ],

              const SizedBox(height: 12),

              Container(

                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),

                decoration: BoxDecoration(

                  color: Colors.white,

                  borderRadius: BorderRadius.circular(16),

                  boxShadow: [

                    BoxShadow(

                      color: palette.accent.withValues(alpha: 0.15),

                      blurRadius: 16,

                      offset: const Offset(0, 4),

                    ),

                  ],

                ),

                child: Text(

                  '「 ${widget.payload.copyText} 」',

                  style: TextStyle(fontSize: 16, color: palette.textPrimary),

                ),

              ),

              const SizedBox(height: 12),

              Text('来自 ${widget.payload.senderNickname}', style: TextStyle(color: palette.textSecondary)),

              const Spacer(),

              FilledButton(

                onPressed: _ackReady ? () => _close(context, ref) : null,

                child: Text(_ackReady ? '收到啦' : '播放中…'),

              ),

            ],

          ),

        ),

      ),

    );

  }



  Future<void> _close(BuildContext context, WidgetRef ref) async {

    await guardApi(

      () => ref.read(interactionRepositoryProvider).markRead([widget.payload.eventId]),

    );

    if (context.mounted) context.pop();

  }

}

