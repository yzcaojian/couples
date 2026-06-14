import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';



import '../../features/auth/login_page.dart';

import '../../features/home/home_shell.dart';

import '../../features/pair/pair_page.dart';

import '../../features/receive/receive_page.dart';

import '../../features/settings/settings_pages.dart';

import '../../features/session/session_controller.dart';



final appRouterProvider = Provider<GoRouter>((ref) {

  final session = ref.watch(sessionProvider);



  return GoRouter(

    initialLocation: '/login',

    refreshListenable: _RouterRefresh(ref),

    redirect: (context, state) {

      final loading = session.isLoading;

      final loggedIn = session.valueOrNull?.isLoggedIn ?? false;

      final paired = session.valueOrNull?.isPaired ?? false;

      final path = state.uri.path;



      if (loading) return null;

      if (!loggedIn && path != '/login') return '/login';

      if (loggedIn && path == '/login') {

        return paired ? '/home' : '/pair';

      }

      if (loggedIn && !paired && !path.startsWith('/settings') && path != '/pair') return '/pair';

      if (loggedIn && paired && path == '/pair') return '/home';

      return null;

    },

    routes: [

      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),

      GoRoute(path: '/pair', builder: (_, __) => const PairPage()),

      GoRoute(path: '/home', builder: (_, __) => const HomeShell()),

      GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),

      GoRoute(path: '/settings/widget', builder: (_, __) => const WidgetConfigPage()),

      GoRoute(

        path: '/receive',

        builder: (_, state) => ReceivePage(payload: state.extra as ReceivePayload),

      ),

    ],

  );

});



class ReceivePayload {

  ReceivePayload({

    required this.eventId,

    required this.interactionCode,

    required this.name,

    required this.copyText,

    required this.senderNickname,

    this.hapticPattern = 'V-01',

    this.burstCount = 1,

  });



  final String eventId;

  final String interactionCode;

  final String name;

  final String copyText;

  final String senderNickname;

  final String hapticPattern;

  final int burstCount;

}



class _RouterRefresh extends ChangeNotifier {

  _RouterRefresh(this._ref) {

    _ref.listen(sessionProvider, (_, __) => notifyListeners());

  }



  final Ref _ref;

}


