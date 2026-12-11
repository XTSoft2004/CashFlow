import 'package:flutter/material.dart';
import 'package:cash_flow/app/di/app_dependencies.dart';
import 'package:cash_flow/ui/features/analytics/views/analytics_screen.dart';
import 'package:cash_flow/ui/features/auto_sync/views/auto_sync_screen.dart';
import 'package:cash_flow/ui/features/dashboard/views/dashboard_screen.dart';
import 'package:cash_flow/ui/features/settings/views/settings_wallets_screen.dart';
import 'package:cash_flow/ui/features/shell/views/widgets/cashflow_bottom_nav.dart';
import 'package:cash_flow/ui/features/transactions/views/transactions_map_screen.dart';
import 'package:cash_flow/ui/features/transactions/views/transactions_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      widget.dependencies.autoSyncViewModel.startListeningNotifications,
    );
  }

  static const _navItems = [
    CashFlowNavItem(
      label: 'Tổng quan',
      icon: Icons.space_dashboard_outlined,
      selectedIcon: Icons.space_dashboard_rounded,
    ),
    CashFlowNavItem(
      label: 'Giao dịch',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
    ),
    CashFlowNavItem(
      label: 'Bản đồ',
      icon: Icons.map_outlined,
      selectedIcon: Icons.map_rounded,
      isCenterHighlight: true,
    ),
    CashFlowNavItem(
      label: 'Thống kê',
      icon: Icons.donut_large_outlined,
      selectedIcon: Icons.donut_large_rounded,
    ),
    CashFlowNavItem(
      label: 'Cài đặt',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
    ),
  ];

  void _onSelectTab(int index) {
    setState(() => _selectedIndex = index);
    switch (index) {
      case 0:
        widget.dependencies.dashboardViewModel.load();
      case 1:
      case 2:
        widget.dependencies.transactionsViewModel.load();
      case 3:
        widget.dependencies.analyticsViewModel.load();
      case 4:
        widget.dependencies.settingsViewModel.load();
    }
  }

  void _openAutoSync() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AutoSyncScreen(
          viewModel: widget.dependencies.autoSyncViewModel,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardScreen(
            viewModel: widget.dependencies.dashboardViewModel,
            categoryTagRepository: widget.dependencies.categoryTagRepository,
            onOpenTransactions: () => _onSelectTab(1),
            onOpenAutoSync: _openAutoSync,
          ),
          TransactionsScreen(
            viewModel: widget.dependencies.transactionsViewModel,
            categoryTagRepository: widget.dependencies.categoryTagRepository,
          ),
          TransactionsMapScreen(
            viewModel: widget.dependencies.transactionsViewModel,
            categoryTagRepository: widget.dependencies.categoryTagRepository,
          ),
          AnalyticsScreen(
            viewModel: widget.dependencies.analyticsViewModel,
            categoryTagRepository: widget.dependencies.categoryTagRepository,
          ),
          SettingsWalletsScreen(
            viewModel: widget.dependencies.settingsViewModel,
            categoryTagRepository: widget.dependencies.categoryTagRepository,
            analyticsViewModel: widget.dependencies.analyticsViewModel,
          ),
        ],
      ),
      bottomNavigationBar: CashFlowBottomNav(
        selectedIndex: _selectedIndex,
        onSelect: _onSelectTab,
        items: _navItems,
      ),
    );
  }
}
