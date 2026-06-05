import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';



import '../../core/api/api_exception.dart';

import '../../core/theme/theme_controller.dart';

import '../../core/theme/theme_picker.dart';

import '../../data/repositories/app_repositories.dart';

import '../session/session_controller.dart';



class PairPage extends ConsumerStatefulWidget {

  const PairPage({super.key});



  @override

  ConsumerState<PairPage> createState() => _PairPageState();

}



class _PairPageState extends ConsumerState<PairPage> {

  final _codeController = TextEditingController();

  String? _myInviteCode;

  bool _loading = false;

  String? _error;



  Future<void> _createInvite() async {

    setState(() {

      _loading = true;

      _error = null;

    });

    try {

      final invite = await guardApi(() => ref.read(pairRepositoryProvider).createInvite());

      setState(() => _myInviteCode = invite.inviteCode);

    } on ApiException catch (e) {

      setState(() => _error = e.message);

    } finally {

      setState(() => _loading = false);

    }

  }



  Future<void> _join() async {

    setState(() {

      _loading = true;

      _error = null;

    });

    try {

      await guardApi(

        () => ref.read(pairRepositoryProvider).joinPair(_codeController.text.trim()),

      );

      await ref.read(sessionProvider.notifier).refreshUser();

      if (mounted) context.go('/home');

    } on ApiException catch (e) {

      setState(() => _error = e.message);

    } finally {

      setState(() => _loading = false);

    }

  }



  @override

  Widget build(BuildContext context) {

    final palette = ref.watch(appPaletteProvider);



    return Scaffold(

      appBar: AppBar(

        title: const Text('绑定 TA'),

        actions: [

          IconButton(

            icon: const Icon(Icons.palette_outlined),

            tooltip: '主题色系',

            onPressed: () => showThemePickerSheet(context),

          ),

        ],

      ),

      body: Padding(

        padding: const EdgeInsets.all(24),

        child: Column(

          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [

            Text(

              '严格 1v1，只能绑定一位伴侣',

              style: TextStyle(color: palette.textSecondary),

            ),

            const SizedBox(height: 24),

            Card(

              child: Padding(

                padding: const EdgeInsets.all(16),

                child: Column(

                  crossAxisAlignment: CrossAxisAlignment.stretch,

                  children: [

                    const Text('我创建配对码', style: TextStyle(fontWeight: FontWeight.bold)),

                    const SizedBox(height: 12),

                    if (_myInviteCode != null)

                      SelectableText(

                        _myInviteCode!,

                        textAlign: TextAlign.center,

                        style: TextStyle(

                          fontSize: 32,

                          letterSpacing: 8,

                          color: palette.accent,

                        ),

                      ),

                    const SizedBox(height: 12),

                    OutlinedButton(

                      onPressed: _loading ? null : _createInvite,

                      child: const Text('生成配对码'),

                    ),

                    if (_myInviteCode != null)

                      TextButton(

                        onPressed: () => Clipboard.setData(ClipboardData(text: _myInviteCode!)),

                        child: const Text('复制配对码'),

                      ),

                  ],

                ),

              ),

            ),

            const SizedBox(height: 16),

            Card(

              child: Padding(

                padding: const EdgeInsets.all(16),

                child: Column(

                  crossAxisAlignment: CrossAxisAlignment.stretch,

                  children: [

                    const Text('我输入 TA 的配对码', style: TextStyle(fontWeight: FontWeight.bold)),

                    const SizedBox(height: 12),

                    TextField(

                      controller: _codeController,

                      keyboardType: TextInputType.number,

                      decoration: const InputDecoration(hintText: '6 位配对码'),

                    ),

                    const SizedBox(height: 12),

                    FilledButton(

                      onPressed: _loading ? null : _join,

                      child: const Text('确认绑定'),

                    ),

                  ],

                ),

              ),

            ),

            if (_error != null) ...[

              const SizedBox(height: 12),

              Text(_error!, style: const TextStyle(color: Colors.redAccent)),

            ],

          ],

        ),

      ),

    );

  }

}

