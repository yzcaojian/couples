import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_ui.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/theme/theme_picker.dart';
import '../session/session_controller.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _phoneController = TextEditingController(text: '13800000001');
  final _codeController = TextEditingController(text: '123456');
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    await _loginWith(_phoneController.text.trim(), _codeController.text.trim());
  }

  Future<void> _quickLogin(String phone) async {
    _phoneController.text = phone;
    _codeController.text = '123456';
    await _loginWith(phone, '123456');
  }

  Future<void> _loginWith(String phone, String code) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(sessionProvider.notifier).login(phone, code);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = '登录失败，请确认后端已启动');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final palette = ref.watch(appPaletteProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppUi.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Text(
                '情侣互动',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '一键发送想你了，不用聊天',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: palette.textSecondary),
              ),
              const SizedBox(height: 24),
              const ThemePicker(compact: true),
              if (kDebugMode && kIsWeb) ...[
                const SizedBox(height: 16),
                AppSurface(
                  palette: palette,
                  padding: const EdgeInsets.all(12),
                  background: palette.accent.withValues(alpha: 0.08),
                  accentBorder: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppHintRow(
                        palette: palette,
                        icon: Icons.groups_outlined,
                        text: 'Web 双人体验：开两个窗口，各点一个按钮',
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _loading || session.isLoading
                                  ? null
                                  : () => _quickLogin('13800000001'),
                              child: const Text('用户 A'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _loading || session.isLoading
                                  ? null
                                  : () => _quickLogin('13800000002'),
                              child: const Text('用户 B'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              AppSurface(
                palette: palette,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: '手机号'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: '验证码'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppSurface(
                palette: palette,
                padding: const EdgeInsets.all(12),
                background: palette.accent.withValues(alpha: 0.06),
                accentBorder: true,
                child: AppHintRow(
                  palette: palette,
                  icon: Icons.developer_mode_outlined,
                  text: '开发模式：验证码固定 123456，无需发短信。\n请确保后端运行在 http://127.0.0.1:8000',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                AppErrorText(_error!),
              ],
              const Spacer(),
              FilledButton(
                onPressed: _loading || session.isLoading ? null : _login,
                child: Text(_loading || session.isLoading ? '登录中…' : '登录'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
