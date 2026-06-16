import 'package:flutter/foundation.dart';

const _apiBaseFromDefine = String.fromEnvironment('API_BASE_URL');

/// Android 真机 USB：127.0.0.1 + adb reverse tcp:8000 tcp:8000（不依赖 WiFi）
const _androidDevLanBase = 'http://127.0.0.1:8000/v1';
const _localDevBase = 'http://127.0.0.1:8000/v1';

String get kApiBaseUrl {
  if (_apiBaseFromDefine.isNotEmpty) return _apiBaseFromDefine;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return _androidDevLanBase;
  }
  return _localDevBase;
}

String get kClientPlatform {
  if (kIsWeb) return 'web';
  switch (defaultTargetPlatform) {
    case TargetPlatform.iOS:
      return 'ios';
    case TargetPlatform.android:
      return 'android';
    default:
      return 'desktop';
  }
}

const String kClientVersion = '0.1.0';
