import 'dart:async';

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
  Timer? _invitePoll;

  @override
  void dispose() {
    _invitePoll?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _createInvite() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final invite = await guardApi(() => ref.read(pairRepositoryProvider).createInvite());
      setState(() => _myInviteCode = invite.inviteCode);
      _startInvitePolling();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      setState(() => _loading = false);
    }
  }

  void _startInvitePolling() {
    _invitePoll?.cancel();
    _invitePoll = Timer.periodic(const Duration(seconds: 2), (_) => _pollInviteStatus());
  }

  Future<void> _pollInviteStatus() async {
    if (_myInviteCode == null || !mounted) return;
    try {
      final status = await guardApi(() => ref.read(pairRepositoryProvider).getInviteStatus());
      if (status.status == 'completed') {
        _invitePoll?.cancel();
        await ref.read(sessionProvider.notifier).refreshUser();
        if (mounted) context.go('/home');
      } else if (status.status == 'expired') {
        if (mounted) setState(() => _myInviteCode = null);
        _invitePoll?.cancel();
      }
    } catch (_) {
      // 轮询失败忽略，下次再试
    }
  }

  Future<void> _join() async {
    final code = _codeController.text.trim();
    if (code.length != 6) {
      setState(() => _error = '请输入 6 位邀请码');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await guardApi(() => ref.read(pairRepositoryProvider).joinPair(code));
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
              '不用扫码，6 位邀请码即可绑定（严格 1v1）',
              style: TextStyle(color: palette.textSecondary),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('我发起邀请', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(
                      '生成邀请码发给 TA，对方输入后即可绑定',
                      style: TextStyle(fontSize: 13, color: palette.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    if (_myInviteCode != null) ...[
                      SelectableText(
                        _myInviteCode!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 36,
                          letterSpacing: 10,
                          fontWeight: FontWeight.bold,
                          color: palette.accent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '等待 TA 输入…（自动检测绑定成功）',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: palette.textSecondary),
                      ),
                    ],
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _loading ? null : _createInvite,
                      child: Text(_myInviteCode == null ? '生成邀请码' : '重新生成'),
                    ),
                    if (_myInviteCode != null)
                      TextButton(
                        onPressed: () => Clipboard.setData(ClipboardData(text: _myInviteCode!)),
                        child: const Text('复制邀请码'),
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
                    const Text('我输入 TA 的邀请码', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration: const InputDecoration(
                        hintText: '6 位数字邀请码',
                        counterText: '',
                      ),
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
