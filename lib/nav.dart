import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:positive_phill/models/rescue_intent.dart';
import 'package:positive_phill/screens/favorites_screen.dart';
import 'package:positive_phill/screens/glance_screen.dart';
import 'package:positive_phill/screens/home_screen.dart';
import 'package:positive_phill/screens/rescue_flow_screen.dart';
import 'package:positive_phill/screens/rescue_screen.dart';
import 'package:positive_phill/screens/session_flow_screen.dart';
import 'package:positive_phill/screens/settings_screen.dart';
import 'package:positive_phill/screens/stay_screen.dart';
import 'package:positive_phill/screens/webview_screen.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (context, state) => NoTransitionPage(
          child: const HomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.glance,
        name: 'glance',
        pageBuilder: (context, state) => MaterialPage(
          child: const GlanceScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.stay,
        name: 'stay',
        pageBuilder: (context, state) {
          final extra = state.extra;
          final line =
              extra is String ? extra : state.uri.queryParameters['line'];
          return MaterialPage(
            child: StayScreen(initialLine: line),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.session,
        name: 'session',
        pageBuilder: (context, state) => MaterialPage(
          child: const SessionFlowScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        pageBuilder: (context, state) => MaterialPage(
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.webview,
        name: 'webview',
        pageBuilder: (context, state) => MaterialPage(
          child: const WebViewScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.favorites,
        name: 'favorites',
        pageBuilder: (context, state) => MaterialPage(
          child: const FavoritesScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.rescueFlow,
        name: 'rescueFlow',
        pageBuilder: (context, state) {
          final raw = state.pathParameters['intent'];
          final intent = RescueIntent.fromId(raw);
          return MaterialPage(
            child: RescueFlowScreen(intent: intent),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.rescue,
        name: 'rescue',
        pageBuilder: (context, state) => MaterialPage(
          child: const RescueScreen(),
        ),
      ),
    ],
  );
}

class AppRoutes {
  static const String home = '/';
  static const String glance = '/glance';
  static const String stay = '/stay';
  static const String session = '/session';
  static const String settings = '/settings';
  static const String webview = '/webview';
  static const String favorites = '/favorites';
  static const String rescue = '/rescue';
  /// go_router path pattern for `/rescue/flow/:intent`.
  ///
  /// In [AppRouter.router]'s `routes` list, register this [GoRoute] before the
  /// `/rescue` one so the more specific `/rescue/flow/:intent` wins over `/rescue`.
  static const String rescueFlow = '/rescue/flow/:intent';

  /// Concrete path for navigation (deeplink / refresh safe; no [extra]).
  static String rescueFlowPath(RescueIntent intent) =>
      '/rescue/flow/${intent.id}';
}
