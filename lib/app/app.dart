import 'package:flutter/material.dart';
import 'package:cash_flow/app/di/app_dependencies.dart';
import 'package:cash_flow/app/router/app_router.dart';
import 'package:cash_flow/core/theme/app_theme.dart';
import 'package:cash_flow/ui/components/category_style_scope.dart';

class CashFlowApp extends StatefulWidget {
  const CashFlowApp({super.key, this.dependencies});

  final AppDependencies? dependencies;

  @override
  State<CashFlowApp> createState() => _CashFlowAppState();
}

class _CashFlowAppState extends State<CashFlowApp> {
  late final AppDependencies _dependencies;
  late final bool _ownsDependencies;

  @override
  void initState() {
    super.initState();
    _ownsDependencies = widget.dependencies == null;
    _dependencies = widget.dependencies ?? AppDependencies.create();
  }

  @override
  void dispose() {
    if (_ownsDependencies) {
      _dependencies.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CashFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      builder: (context, child) => CategoryStyleScope(
        repository: _dependencies.categoryTagRepository,
        child: child ?? const SizedBox.shrink(),
      ),
      initialRoute: AppRoutes.dashboard,
      onGenerateRoute: (settings) =>
          AppRouter.onGenerateRoute(settings, _dependencies),
    );
  }
}
