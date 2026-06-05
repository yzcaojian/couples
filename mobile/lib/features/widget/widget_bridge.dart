import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:quick_actions/quick_actions.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/api_config.dart';
import '../../data/models/app_models.dart';
import '../../data/repositories/app_repositories.dart';

const androidWidgetProvider = 'CouplesWidgetProvider';
const androidWidgetMediumProvider = 'CouplesMediumWidgetProvider';
const iosWidgetName = 'CouplesWidget';
const appGroupId = 'group.com.couples.app';

class WidgetBridge {
  WidgetBridge._();

  static final _appLinks = AppLinks();
  static final _quickActions = const QuickActions();

  static Future<void> initialize({
    required void Function(Uri uri) onDeepLink,
    required Future<void> Function(String code) onQuickSend,
  }) async {
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await HomeWidget.setAppGroupId(appGroupId);
        HomeWidget.registerInteractivityCallback(widgetBackgroundCallback);
      } catch (e) {
        debugPrint('[Widget] init skipped: $e');
      }
    }

    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      _quickActions.initialize((shortcutType) async {
        if (shortcutType.startsWith('send_')) {
          final code = shortcutType.replaceFirst('send_', '');
          await onQuickSend(code);
        }
      });
    }

    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) onDeepLink(initial);
      _appLinks.uriLinkStream.listen(onDeepLink);
    } catch (e) {
      debugPrint('[DeepLink] init error: $e');
    }
  }

  static Future<void> syncFromSession({
    required UserMe user,
    required InteractionCatalog catalog,
    required String accessToken,
    String? widgetToken,
  }) async {
    if (kIsWeb) return;

    await persistWidgetCredentials(
      accessToken: accessToken,
      widgetToken: widgetToken,
      apiBaseUrl: kApiBaseUrl,
    );

    final partnerName = user.partner?.nickname ?? 'TA';
    final small = catalog.find(user.widgetConfig.smallCode);
    final mediumNames = user.widgetConfig.mediumCodes
        .map((c) => catalog.find(c)?.name ?? c)
        .join('|');

    await HomeWidget.saveWidgetData<String>('partner_name', partnerName);
    await HomeWidget.saveWidgetData<String>('small_code', user.widgetConfig.smallCode);
    await HomeWidget.saveWidgetData<String>('small_label', small?.name ?? '想你了');
    await HomeWidget.saveWidgetData<String>('medium_codes', user.widgetConfig.mediumCodes.join(','));
    await HomeWidget.saveWidgetData<String>('medium_labels', mediumNames);
    await HomeWidget.saveWidgetData<bool>('is_paired', user.isPaired);
    await HomeWidget.saveWidgetData<bool>('widget_sent_flash', false);

    await refreshWidgets();
    await _syncQuickActions(user, catalog);
  }

  static Future<void> refreshWidgets() async {
    if (kIsWeb) return;
    try {
      await HomeWidget.updateWidget(androidName: androidWidgetProvider);
      await HomeWidget.updateWidget(androidName: androidWidgetMediumProvider);
      await HomeWidget.updateWidget(iOSName: iosWidgetName);
    } catch (e) {
      debugPrint('[Widget] refresh: $e');
    }
  }

  static Future<void> flashSentState() async {
    if (kIsWeb) return;
    await HomeWidget.saveWidgetData<bool>('widget_sent_flash', true);
    await refreshWidgets();
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    await HomeWidget.saveWidgetData<bool>('widget_sent_flash', false);
    await refreshWidgets();
  }

  static Future<void> _syncQuickActions(UserMe user, InteractionCatalog catalog) async {
    if (kIsWeb) return;
    final third = catalog.find(user.widgetConfig.quickActionThirdCode);
    await _quickActions.setShortcutItems([
      ShortcutItem(type: 'send_miss_you', localizedTitle: '想你了', icon: 'icon_miss_you'),
      ShortcutItem(type: 'send_call', localizedTitle: '呼叫', icon: 'icon_call'),
      ShortcutItem(
        type: 'send_${user.widgetConfig.quickActionThirdCode}',
        localizedTitle: third?.name ?? '加油',
        icon: 'icon_custom',
      ),
    ]);
  }

  static Future<void> markWidgetAdded(bool added) async {
    if (kIsWeb) return;
    await HomeWidget.saveWidgetData<bool>('widget_added', added);
    await refreshWidgets();
  }
}

@pragma('vm:entry-point')
Future<void> widgetBackgroundCallback(Uri? uri) async {
  if (uri == null) return;
  if (uri.host != 'send') return;

  final code = uri.queryParameters['code'] ?? 'miss_you';
  final prefs = await SharedPreferences.getInstance();
  final token = await resolveWidgetAuthToken(prefs);
  if (token.isEmpty) return;

  try {
    await sendInteractionFromWidget(interactionCode: code, token: token);
    await HomeWidget.saveWidgetData<bool>('widget_sent_flash', true);
    await HomeWidget.updateWidget(androidName: androidWidgetProvider);
    await HomeWidget.updateWidget(androidName: androidWidgetMediumProvider);
  } catch (e) {
    debugPrint('[Widget] background send failed: $e');
  }
}

/// 解析 Deep Link：couplesapp://widget/send?code=miss_you
Uri? parseAppDeepLink(Uri uri) {
  if (uri.scheme != 'couplesapp') return null;
  return uri;
}

String? deepLinkInteractionCode(Uri uri) {
  if (uri.host == 'widget' && uri.pathSegments.isNotEmpty && uri.pathSegments.first == 'send') {
    return uri.queryParameters['code'] ?? 'miss_you';
  }
  if (uri.host == 'send') {
    return uri.queryParameters['code'] ?? uri.queryParameters['type'] ?? 'miss_you';
  }
  return null;
}

String? deepLinkRoute(Uri uri) {
  if (uri.host == 'pair') return '/pair';
  if (uri.host == 'widget' && uri.pathSegments.contains('config')) return '/settings/widget';
  if (uri.host == 'settings') return '/settings';
  return null;
}
