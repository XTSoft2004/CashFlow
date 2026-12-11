import 'package:cash_flow/data/repositories/in_memory_budget_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_cash_entry_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/data/services/local_cash_storage_service.dart';
import 'package:cash_flow/domain/repositories/budget_repository.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/features/analytics/view_models/analytics_view_model.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';
import 'package:cash_flow/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:cash_flow/ui/features/transactions/view_models/transactions_view_model.dart';

/// Explicit, zero-magic dependency container constructed at app startup.
class AppDependencies {
  AppDependencies({
    required this.cashEntryRepository,
    required this.budgetRepository,
    required this.categoryTagRepository,
    required this.dashboardViewModel,
    required this.transactionsViewModel,
    required this.analyticsViewModel,
    required this.autoSyncViewModel,
    required this.settingsViewModel,
  });

  factory AppDependencies.create() {
    final storage = LocalCashStorageService();
    final repository = InMemoryCashEntryRepository(storage: storage);
    final budgetRepo = InMemoryBudgetRepository();
    final categoryTagRepo = InMemoryCategoryTagRepository();
    return AppDependencies(
      cashEntryRepository: repository,
      budgetRepository: budgetRepo,
      categoryTagRepository: categoryTagRepo,
      dashboardViewModel: DashboardViewModel(repository: repository),
      transactionsViewModel: TransactionsViewModel(repository: repository),
      analyticsViewModel: AnalyticsViewModel(
        entryRepository: repository,
        budgetRepository: budgetRepo,
      ),
      autoSyncViewModel: AutoSyncViewModel(
        repository: repository,
        budgetRepository: budgetRepo,
        categoryTagRepository: categoryTagRepo,
      ),
      settingsViewModel: SettingsViewModel(repository: repository),
    );
  }

  final CashEntryRepository cashEntryRepository;
  final BudgetRepository budgetRepository;
  final CategoryTagRepository categoryTagRepository;
  final DashboardViewModel dashboardViewModel;
  final TransactionsViewModel transactionsViewModel;
  final AnalyticsViewModel analyticsViewModel;
  final AutoSyncViewModel autoSyncViewModel;
  final SettingsViewModel settingsViewModel;

  void dispose() {
    dashboardViewModel.dispose();
    transactionsViewModel.dispose();
    analyticsViewModel.dispose();
    autoSyncViewModel.dispose();
    settingsViewModel.dispose();
  }
}
