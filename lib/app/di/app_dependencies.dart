import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/data/repositories/in_memory_budget_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_cash_entry_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_debt_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_wallet_transfer_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_budget_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_cash_entry_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_category_tag_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_debt_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_wallet_transfer_repository.dart';
import 'package:cash_flow/data/services/app_settings_storage.dart';
import 'package:cash_flow/data/services/app_update_service.dart';
import 'package:cash_flow/data/services/database_backup_service.dart';
import 'package:cash_flow/data/services/learned_category_service.dart';
import 'package:cash_flow/data/services/local_cash_storage_service.dart';
import 'package:cash_flow/data/services/template_service.dart';
import 'package:cash_flow/domain/repositories/budget_repository.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/domain/repositories/debt_repository.dart';
import 'package:cash_flow/domain/repositories/wallet_transfer_repository.dart';
import 'package:cash_flow/ui/features/analytics/view_models/analytics_view_model.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';
import 'package:cash_flow/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:cash_flow/ui/features/debt/view_models/debt_view_model.dart';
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
    required this.debtViewModel,
    required this.learnedCategoryService,
    required this.templateService,
    required this.appUpdateService,
    this.databaseBackupService,
  });

  factory AppDependencies.create() {
    final isWidgetTest = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('Test');
    final useInMemory = kIsWeb || isWidgetTest;

    late final CashEntryRepository repository;
    late final BudgetRepository budgetRepo;
    late final CategoryTagRepository categoryTagRepo;
    late final WalletTransferRepository transferRepo;
    late final DebtRepository debtRepo;
    AppSettingsStorage? settingsStorage;

    if (useInMemory) {
      final storage = LocalCashStorageService();
      repository = InMemoryCashEntryRepository(storage: storage);
      budgetRepo = InMemoryBudgetRepository();
      categoryTagRepo = InMemoryCategoryTagRepository();
      transferRepo = InMemoryWalletTransferRepository();
      debtRepo = InMemoryDebtRepository();
    } else {
      final db = AppDatabase.instance;
      repository = SqliteCashEntryRepository(database: db);
      budgetRepo = SqliteBudgetRepository(database: db);
      categoryTagRepo = SqliteCategoryTagRepository(database: db);
      transferRepo = SqliteWalletTransferRepository(database: db);
      debtRepo = SqliteDebtRepository(database: db);
      settingsStorage = AppSettingsStorage(database: db);
    }

    final learnedCategoryService = LearnedCategoryService(
      settingsStorage: settingsStorage,
    );
    final templateService = TemplateService(
      settingsStorage: settingsStorage,
    );
    final settingsViewModel = SettingsViewModel(
      repository: repository,
      transferRepository: transferRepo,
      debtRepository: debtRepo,
      categoryTagRepository: categoryTagRepo,
      settingsStorage: settingsStorage,
    );
    final debtViewModel = DebtViewModel(
      repository: debtRepo,
      hideAmounts: () => settingsViewModel.state.hideAmountInNotifications,
    );
    settingsViewModel.addListener(debtViewModel.onSettingsChanged);
    final appUpdateService = AppUpdateService(
      settingsStorage: settingsStorage,
    );
    final databaseBackupService = useInMemory
        ? null
        : DatabaseBackupService(database: AppDatabase.instance);

    return AppDependencies(
      cashEntryRepository: repository,
      budgetRepository: budgetRepo,
      categoryTagRepository: categoryTagRepo,
      learnedCategoryService: learnedCategoryService,
      templateService: templateService,
      appUpdateService: appUpdateService,
      databaseBackupService: databaseBackupService,
      dashboardViewModel: DashboardViewModel(
        repository: repository,
        budgetRepository: budgetRepo,
        hideUntilSettingsLoad: settingsStorage != null,
      ),
      transactionsViewModel: TransactionsViewModel(
        repository: repository,
        transferRepository: transferRepo,
        debtRepository: debtRepo,
        learnedCategoryService: learnedCategoryService,
      ),
      analyticsViewModel: AnalyticsViewModel(
        entryRepository: repository,
        budgetRepository: budgetRepo,
      ),
      autoSyncViewModel: AutoSyncViewModel(
        repository: repository,
        budgetRepository: budgetRepo,
        categoryTagRepository: categoryTagRepo,
        learnedCategoryService: learnedCategoryService,
        emailAvailable: !useInMemory,
        hideAmountsInNotifications: () =>
            settingsViewModel.state.hideAmountInNotifications,
        shouldSaveLocation: settingsViewModel.shouldSaveLocation,
      ),
      settingsViewModel: settingsViewModel,
      debtViewModel: debtViewModel,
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
  final DebtViewModel debtViewModel;
  final LearnedCategoryService learnedCategoryService;
  final TemplateService templateService;
  final AppUpdateService appUpdateService;
  final DatabaseBackupService? databaseBackupService;

  void dispose() {
    dashboardViewModel.dispose();
    transactionsViewModel.dispose();
    analyticsViewModel.dispose();
    autoSyncViewModel.dispose();
    settingsViewModel.dispose();
    debtViewModel.dispose();
    templateService.dispose();
  }
}
