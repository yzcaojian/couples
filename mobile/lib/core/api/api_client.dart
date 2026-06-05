import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/api_config.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: kApiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'X-Client-Platform': kClientPlatform,
          'X-Client-Version': kClientVersion,
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_accessToken != null) {
            options.headers['Authorization'] = 'Bearer $_accessToken';
          }
          if (kDebugMode) {
            debugPrint('[API] ${options.method} ${options.uri}');
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          final data = response.data;
          if (data is Map && data.containsKey('code')) {
            final code = data['code'] as int? ?? 0;
            if (code != 0) {
              handler.reject(
                DioException(
                  requestOptions: response.requestOptions,
                  response: response,
                  error: ApiException(
                    code: code,
                    message: data['message']?.toString() ?? '请求失败',
                    statusCode: response.statusCode,
                  ),
                ),
              );
              return;
            }
          }
          handler.next(response);
        },
        onError: (error, handler) {
          if (error.error is ApiException) {
            handler.next(error);
            return;
          }
          handler.next(
            DioException(
              requestOptions: error.requestOptions,
              response: error.response,
              error: ApiException(
                code: 50000,
                message: '网络走丢了，再试一次？',
                statusCode: error.response?.statusCode,
              ),
            ),
          );
        },
      ),
    );
  }

  late final Dio dio;
  String? _accessToken;

  void setAccessToken(String? token) {
    _accessToken = token;
  }

  T unwrapData<T>(Response<dynamic> response, T Function(dynamic json) fromJson) {
    final body = response.data as Map<String, dynamic>;
    return fromJson(body['data']);
  }

  void dispose() {
    dio.close();
  }
}

ApiException parseApiError(Object error) {
  if (error is DioException && error.error is ApiException) {
    return error.error! as ApiException;
  }
  return ApiException(code: 50000, message: '网络走丢了，再试一次？');
}
