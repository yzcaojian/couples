import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/app_models.dart';
import '../../data/repositories/app_repositories.dart';
import '../../core/api/api_providers.dart';
import '../widget/widget_bridge.dart';

final sessionProvider = AsyncNotifierProvider<SessionNotifier, SessionState>(
  SessionNotifier.new,
);

class SessionState {
  SessionState({
    this.accessToken,
    this.refreshToken,
    this.user,
    this.catalog,
  });

  final String? accessToken;
  final String? refreshToken;
  final UserMe? user;
  final InteractionCatalog? catalog;

  bool get isLoggedIn => accessToken != null;
  bool get isPaired => user?.isPaired ?? false;

  SessionState copyWith({
    String? accessToken,
    String? refreshToken,
    UserMe? user,
    InteractionCatalog? catalog,
  }) {
    return SessionState(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      user: user ?? this.user,
      catalog: catalog ?? this.catalog,
    );
  }
}

class SessionNotifier extends AsyncNotifier<SessionState> {
  static const _tokenKey = 'access_token';
  static const _refreshKey = 'refresh_token';
  static const _widgetTokenKey = 'widget_token';

  @override
  Future<SessionState> build() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final refresh = prefs.getString(_refreshKey);
    if (token == null) {
      return SessionState();
    }
    ref.setAccessToken(token);
    try {
      final user = await guardApi(() => ref.read(userRepositoryProvider).getMe());
      final catalog = await guardApi(() => ref.read(interactionRepositoryProvider).getCatalog());
      final session = SessionState(accessToken: token, refreshToken: refresh, user: user, catalog: catalog);
      await _syncWidget(session);
      return session;
    } catch (_) {
      await prefs.remove(_tokenKey);
      await prefs.remove(_refreshKey);
      ref.setAccessToken(null);
      return SessionState();
    }
  }

  Future<void> login(String phone, String code) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final result = await ref.read(authRepositoryProvider).login(phone: phone, code: code);
      ref.setAccessToken(result.accessToken);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, result.accessToken);
      await prefs.setString(_refreshKey, result.refreshToken);
      final user = await ref.read(userRepositoryProvider).getMe();
      final catalog = await ref.read(interactionRepositoryProvider).getCatalog();
      final session = SessionState(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
        user: user,
        catalog: catalog,
      );
      await _syncWidget(session);
      return session;
    });
  }

  Future<void> refreshUser() async {
    final current = state.valueOrNull;
    if (current == null || !current.isLoggedIn) return;
    final user = await ref.read(userRepositoryProvider).getMe();
    final next = current.copyWith(user: user);
    state = AsyncData(next);
    await _syncWidget(next);
  }

  Future<void> updateSettings(UserSettings settings) async {
    final current = state.valueOrNull;
    if (current?.user == null) return;
    state = AsyncData(current!.copyWith(user: current.user!.copyWith(settings: settings)));
  }

  Future<void> updateWidgetConfig(WidgetConfig config) async {
    final current = state.valueOrNull;
    if (current?.user == null) return;
    final next = current!.copyWith(user: current.user!.copyWith(widgetConfig: config));
    state = AsyncData(next);
    await _syncWidget(next);
  }

  Future<void> sendInteraction(String code, {String source = 'app'}) async {
    await guardApi(
      () => ref.read(interactionRepositoryProvider).send(interactionCode: code, source: source),
    );
    await WidgetBridge.flashSentState();
  }

  Future<void> logout() async {
    ref.setAccessToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_refreshKey);
    await prefs.remove(_widgetTokenKey);
    state = AsyncData(SessionState());
  }

  Future<void> _syncWidget(SessionState session) async {
    if (session.accessToken == null || session.user == null || session.catalog == null) return;
    try {
      final deviceId = await ensureDeviceId(await SharedPreferences.getInstance());
      final widgetToken = await guardApi(
        () => ref.read(authRepositoryProvider).fetchWidgetToken(deviceId),
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_widgetTokenKey, widgetToken.widgetToken);
      await WidgetBridge.syncFromSession(
        user: session.user!,
        catalog: session.catalog!,
        accessToken: session.accessToken!,
        widgetToken: widgetToken.widgetToken,
      );
    } catch (e) {
      await WidgetBridge.syncFromSession(
        user: session.user!,
        catalog: session.catalog!,
        accessToken: session.accessToken!,
      );
    }
  }
}
