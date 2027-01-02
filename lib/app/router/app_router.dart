import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cash_flow/app/di/app_dependencies.dart';
import 'package:cash_flow/ui/features/onboarding/views/permission_checklist_screen.dart';
import 'package:cash_flow/ui/features/shell/views/main_shell_screen.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/ui/components/atoms/spiral_backdrop.dart';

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
        builder: (_) {
          final shell = MainShellScreen(dependencies: dependencies);
          return !kIsWeb && defaultTargetPlatform == TargetPlatform.android
              ? _AndroidStartupGate(child: shell)
              : shell;
        },
      ),
      _ => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) =>
            const Scaffold(body: Center(child: Text('Route not found'))),
      ),
    };
  }
}

class _AndroidStartupGate extends StatefulWidget {
  const _AndroidStartupGate({required this.child});

  final Widget child;

  @override
  State<_AndroidStartupGate> createState() => _AndroidStartupGateState();
}

class _AndroidStartupGateState extends State<_AndroidStartupGate> {
  late final _startupStatus = PermissionChecklistScreen.readCurrentStatus();
  bool _completedChecklist = false;

  @override
  Widget build(BuildContext context) {
    if (_completedChecklist) return widget.child;

    return FutureBuilder<PermissionChecklistSnapshot>(
      future: _startupStatus,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: AppColors.heroSurface,
            body: SpiralBackdrop(
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.gold,
                  semanticsLabel: 'Đang kiểm tra quyền CashFlow',
                ),
              ),
            ),
          );
        }
        final permissions = snapshot.data;
        if (permissions?.allGranted == true) return widget.child;
        return PermissionChecklistScreen(
          requiredForStartup: true,
          initialSnapshot: permissions,
          onContinue: () => setState(() => _completedChecklist = true),
        );
      },
    );
  }
}
