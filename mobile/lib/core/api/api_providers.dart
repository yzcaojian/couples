import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

final dioProvider = Provider<Dio>((ref) {
  final client = ref.watch(apiClientProvider);
  return client.dio;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  ref.onDispose(client.dispose);
  return client;
});

final accessTokenProvider = StateProvider<String?>((ref) => null);

extension DioAuth on Ref {
  void setAccessToken(String? token) {
    read(accessTokenProvider.notifier).state = token;
    read(apiClientProvider).setAccessToken(token);
  }

  String? get accessToken => read(accessTokenProvider);
}
