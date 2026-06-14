import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/api_config.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/api/api_providers.dart';
import '../models/app_models.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(ref.watch(apiClientProvider));
});

final pairRepositoryProvider = Provider<PairRepository>((ref) {
  return PairRepository(ref.watch(apiClientProvider));
});

final interactionRepositoryProvider = Provider<InteractionRepository>((ref) {
  return InteractionRepository(ref.watch(apiClientProvider));
});

class AuthRepository {
  AuthRepository(this._client);

  final ApiClient _client;

  Future<LoginResult> login({required String phone, required String code}) async {
    final response = await _client.dio.post<Map<String, dynamic>>(
      '/auth/sms/login',
      data: {'phone': phone, 'code': code},
    );
    return LoginResult.fromJson(_client.unwrapData(response, (d) => d));
  }

  Future<WidgetTokenResult> fetchWidgetToken(String deviceId) async {
    final response = await _client.dio.post<Map<String, dynamic>>(
      '/auth/widget-token',
      data: {'deviceId': deviceId},
    );
    return WidgetTokenResult.fromJson(
      _client.unwrapData(response, (d) => d as Map<String, dynamic>),
    );
  }
}

class UserRepository {
  UserRepository(this._client);

  final ApiClient _client;

  Future<UserMe> getMe() async {
    final response = await _client.dio.get<Map<String, dynamic>>('/users/me');
    return UserMe.fromJson(_client.unwrapData(response, (d) => d as Map<String, dynamic>));
  }

  Future<UserSettings> updateSettings(UserSettings settings) async {
    final response = await _client.dio.patch<Map<String, dynamic>>(
      '/users/me/settings',
      data: settings.toJson(),
    );
    return UserSettings.fromJson(_client.unwrapData(response, (d) => d as Map<String, dynamic>));
  }

  Future<WidgetConfig> updateWidgetConfig(WidgetConfig config) async {
    final response = await _client.dio.put<Map<String, dynamic>>(
      '/users/me/widget-config',
      data: config.toJson(),
    );
    return WidgetConfig.fromJson(_client.unwrapData(response, (d) => d as Map<String, dynamic>));
  }

  Future<void> markWidgetAdded(bool added) async {
    await _client.dio.post<Map<String, dynamic>>(
      '/users/me/widget-added',
      data: {'added': added},
    );
  }
}

class PairRepository {
  PairRepository(this._client);

  final ApiClient _client;

  Future<PairInvite> createInvite() async {
    final response = await _client.dio.post<Map<String, dynamic>>('/pairs/invite');
    return PairInvite.fromJson(_client.unwrapData(response, (d) => d as Map<String, dynamic>));
  }

  Future<void> joinPair(String inviteCode) async {
    await _client.dio.post<Map<String, dynamic>>(
      '/pairs/join',
      data: {'inviteCode': inviteCode},
    );
  }

  Future<InviteStatus> getInviteStatus() async {
    final response = await _client.dio.get<Map<String, dynamic>>('/pairs/invite/status');
    return InviteStatus.fromJson(_client.unwrapData(response, (d) => d as Map<String, dynamic>));
  }
}

class InteractionRepository {
  InteractionRepository(this._client);

  final ApiClient _client;

  Future<InteractionCatalog> getCatalog() async {
    final response = await _client.dio.get<Map<String, dynamic>>('/interactions/catalog');
    return InteractionCatalog.fromJson(
      _client.unwrapData(response, (d) => d as Map<String, dynamic>),
    );
  }

  Future<void> send({
    required String interactionCode,
    String source = 'app',
    int burstCount = 1,
  }) async {
    await _client.dio.post<Map<String, dynamic>>(
      '/interactions/send',
      data: {
        'interactionCode': interactionCode,
        'source': source,
        'burstCount': burstCount,
      },
    );
  }

  Future<List<UnreadInteraction>> getUnread(InteractionCatalog catalog) async {
    final response = await _client.dio.get<Map<String, dynamic>>('/interactions/unread');
    final data = _client.unwrapData(response, (d) => d as Map<String, dynamic>);
    final items = data['items'] as List<dynamic>? ?? [];
    final nameMap = {for (final i in catalog.interactions) i.code: i};
    return items.map((raw) {
      final json = raw as Map<String, dynamic>;
      final code = json['interactionCode'] as String;
      final item = nameMap[code];
      final sender = json['sender'] as Map<String, dynamic>;
      return UnreadInteraction(
        eventId: json['eventId'] as String,
        interactionCode: code,
        interactionName: item?.name ?? code,
        senderNickname: sender['nickname'] as String? ?? 'TA',
        copyText: item?.copyText ?? '',
        burstCount: json['burstCount'] as int? ?? 1,
      );
    }).toList();
  }

  Future<void> markRead(List<String> eventIds) async {
    await _client.dio.post<Map<String, dynamic>>(
      '/interactions/read',
      data: {'eventIds': eventIds},
    );
  }
}

Future<T> guardApi<T>(Future<T> Function() run) async {
  try {
    return await run();
  } catch (e) {
    throw parseApiError(e);
  }
}

/// Widget / 快捷发送使用的独立 Dio（可在后台 isolate 调用）
Future<void> sendInteractionFromWidget({
  required String interactionCode,
  required String token,
}) async {
  final dio = Dio(
    BaseOptions(
      baseUrl: kApiBaseUrl,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'X-Client-Platform': 'widget',
      },
    ),
  );
  final response = await dio.post<Map<String, dynamic>>(
    '/interactions/send',
    data: {'interactionCode': interactionCode, 'source': 'widget'},
  );
  final body = response.data;
  if (body != null && body['code'] != 0) {
    throw Exception(body['message']?.toString() ?? '发送失败');
  }
}

Future<String> resolveWidgetAuthToken(SharedPreferences prefs) async {
  final widgetToken = prefs.getString('widget_token');
  if (widgetToken != null && widgetToken.isNotEmpty) return widgetToken;
  return prefs.getString('access_token') ?? '';
}

Future<String> ensureDeviceId(SharedPreferences prefs) async {
  var id = prefs.getString('device_id');
  if (id == null || id.isEmpty) {
    id = const Uuid().v4();
    await prefs.setString('device_id', id);
  }
  return id;
}

Future<void> persistWidgetCredentials({
  required String? accessToken,
  required String? widgetToken,
  required String apiBaseUrl,
}) async {
  final prefs = await SharedPreferences.getInstance();
  if (accessToken != null) await prefs.setString('access_token', accessToken);
  if (widgetToken != null) await prefs.setString('widget_token', widgetToken);
  await prefs.setString('api_base_url', apiBaseUrl);
  if (kDebugMode) {
    debugPrint('[Widget] credentials synced');
  }
}
