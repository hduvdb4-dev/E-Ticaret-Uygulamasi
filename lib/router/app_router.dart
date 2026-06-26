import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:ceptevar/ui/screens/auth/login_screen.dart';
import 'package:ceptevar/ui/screens/checkout/payment_success_screen.dart';
import 'package:ceptevar/ui/shell/app_shell.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

abstract final class AppRoutes {
  static const String home = '/';
  static const String login = '/login';
  static const String paymentSuccess = '/payment-success';
}

abstract final class AppNavigation {
  static bool _resetScheduled = false;

  static void goHome({int tab = 0}) {
    final location = tab == 0
        ? AppRoutes.home
        : '${AppRoutes.home}?tab=$tab';
    _resetTo(location);
  }

  static void goLogin({String? message}) {
    _resetTo(AppRoutes.login, extra: message);
  }

  static void goPaymentSuccess() {
    _resetTo(AppRoutes.paymentSuccess);
  }

  static void _resetTo(String location, {Object? extra}) {
    if (_resetScheduled) return;
    _resetScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          appRouter.go(location, extra: extra);
        } finally {
          _resetScheduled = false;
        }
      });
    });
  }
}

final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: AppRoutes.home,
  routes: [
    GoRoute(
      path: AppRoutes.home,
      builder: (BuildContext context, GoRouterState state) {
        final selectedIndex = int.tryParse(
          state.uri.queryParameters['tab'] ?? '',
        );
        return AppShell(selectedIndex: selectedIndex);
      },
    ),
    GoRoute(
      path: AppRoutes.paymentSuccess,
      builder: (BuildContext context, GoRouterState state) {
        return const PaymentSuccessScreen();
      },
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (BuildContext context, GoRouterState state) {
        return LoginScreen(infoMessage: state.extra as String?);
      },
    ),
  ],
);
