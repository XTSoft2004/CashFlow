import 'package:flutter/material.dart';
import 'package:cash_flow/app/di/app_dependencies.dart';
import 'package:cash_flow/ui/features/shell/views/main_shell_screen.dart';

abstract final class AppRoutes {
  static const String dashboard = '/';
}

/// Centralized route builder.
/// shortcut: Navigator 1.0 onGenerateRoute for the starter base; upgrade to go_router when deep-linking or nested tabs are added.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(
    RouteSettings settings,
    AppDependencies dependencies,
  ) {
    return switch (settings.name) {
      AppRoutes.dashboard || null => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => MainShellScreen(dependencies: dependencies),
      ),
      _ => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Scaffold(
          body: Center(child: Text('Route not found')),
        ),
      ),
    };
  }
}
