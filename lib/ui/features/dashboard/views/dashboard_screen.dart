import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_map_view.dart';
import 'package:cash_flow/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/balance_summary_card.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/budget_status_pill.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/debt_summary_card.dart';
import 'package:cash_flow/ui/features/debt/view_models/debt_view_model.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/add_transaction_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_detail_sheet.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/category_style_scope.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.viewModel,
    this.categoryTagRepository,
    this.onOpenTransactions,
    this.onOpenAutoSync,
    this.onOpenMap,
    this.shouldSaveLocation,
    this.debtViewModel,
    this.onOpenDebts,
  });

  final DashboardViewModel viewModel;
  final CategoryTagRepository? categoryTagRepository;
  final VoidCallback? onOpenTransactions;
  final VoidCallback? onOpenAutoSync;
  final VoidCallback? onOpenMap;
  final Future<bool> Function()? shouldSaveLocation;
  final DebtViewModel? debtViewModel;
  final VoidCallback? onOpenDebts;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(widget.viewModel.load);
  }

  Future<void> _openAddTransactionSheet() async {
    final saveLocation = await widget.shouldSaveLocation?.call() ?? true;
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => AddTransactionSheet(
        saveLocation: saveLocation,
        onSave: widget.viewModel.addEntry,
        categoryTagRepository: widget.categoryTagRepository,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return Scaffold(
      appBar: CashFlowHeader(
        title: 'CashFlow',
        subtitle: 'Tháng ${now.month} · ${now.year}',
        showBrandMark: true,
        showRule: false,
        actions: [
          ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, _) {
              final state = widget.viewModel.state;
              return BudgetStatusPill(
                spent: state.monthExpense,
                budget: state.monthlyBudget,
                isAmountHidden: state.isAmountHidden,
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final state = widget.viewModel.state;

          if (state.isLoading && state.entries.isEmpty) {
            return const Center(
              child: OcMotionPlayer(OcMotion.walk, size: 120, loop: true),
            );
          }

          if (state.errorMessage != null && state.entries.isEmpty) {
            return LoadErrorState(
              title: 'Không thể tải dữ liệu dòng tiền',
              subtitle: state.errorMessage,
              onRetry: widget.viewModel.load,
            );
          }

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                sliver: SliverList.list(
                  children: [
                    RepaintBoundary(
                      child: BalanceSummaryCard(
                        netBalance: state.netBalance,
                        totalIncome: state.monthIncome,
                        totalExpense: state.monthExpense,
                        monthlyBudget: state.monthlyBudget,
                        entries: state.entries,
                        isAmountHidden: state.isAmountHidden,
                        onToggleVisibility:
                            widget.viewModel.toggleAmountVisibility,
                        onQuickAdd: _openAddTransactionSheet,
                        onQuickQr: widget.onOpenAutoSync,
                      ),
                    ),
                    if (widget.debtViewModel case final debts?)
                      DebtSummaryCard(
                        viewModel: debts,
                        isAmountHidden: state.isAmountHidden,
                        onTap: () => widget.onOpenDebts?.call(),
                      ),
                    Container(
                      margin: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.md,
                        AppSpacing.md,
                        0,
                      ),
                      height: (MediaQuery.sizeOf(context).height * .30).clamp(
                        200.0,
                        300.0,
                      ),
                      child: _DashboardMapCard(
                        isAmountHidden: state.isAmountHidden,
                        entries: state.entries,
                        onOpenMap: widget.onOpenMap,
                        onSelectEntry: (entry) {
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            useSafeArea: true,
                            showDragHandle: false,
                            builder: (_) => TransactionDetailSheet(
                              entry: entry,
                              onEdit: () => showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                useSafeArea: true,
                                showDragHandle: false,
                                builder: (_) => AddTransactionSheet(
                                  initialEntry: entry,
                                  onSave: widget.viewModel.updateEntry,
                                  categoryTagRepository:
                                      widget.categoryTagRepository,
                                ),
                              ),
                              onDelete: () =>
                                  widget.viewModel.deleteEntry(entry.id),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DashboardMapCard extends StatelessWidget {
  const _DashboardMapCard({
    required this.entries,
    required this.onSelectEntry,
    required this.isAmountHidden,
    this.onOpenMap,
  });

  final List<CashEntry> entries;
  final ValueChanged<CashEntry> onSelectEntry;
  final bool isAmountHidden;
  final VoidCallback? onOpenMap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final geoEntries = entries
        .where((e) => e.hasLocation && !e.isPending)
        .toList();

    final markers = geoEntries.map((entry) {
      final sign = switch (entry.type) {
        CashEntryType.income => '+',
        CashEntryType.expense => '-',
        CashEntryType.transfer => '⇄ ',
      };
      return CashFlowMapMarker(
        id: entry.id,
        latitude: entry.latitude!,
        longitude: entry.longitude!,
        title: entry.title,
        snippet: isAmountHidden
            ? null
            : '$sign${CurrencyFormatter.formatCompactVnd(entry.amount)}',
        signedAmount: isAmountHidden ? null : entry.signedAmount,
        photoPath: entry.photoPaths.isNotEmpty ? entry.photoPaths.first : null,
        icon: context.categoryIcon(entry.category),
        color: context.categoryColor(entry.category),
        onTap: () => onSelectEntry(entry),
      );
    }).toList();

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs + 2,
              AppSpacing.xs + 2,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(LucideIcons.mapPin, size: 18, color: scheme.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Bản đồ chi tiêu',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (onOpenMap != null) ...[
                  const SizedBox(width: 4),
                  Flexible(
                    flex: 0,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: InkWell(
                        onTap: onOpenMap,
                        borderRadius: AppRadius.chip,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                geoEntries.isEmpty
                                    ? 'Mở rộng'
                                    : '${geoEntries.length} điểm',
                                maxLines: 1,
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                LucideIcons.maximize2,
                                size: 12,
                                color: scheme.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                0,
                AppSpacing.xs,
                AppSpacing.xs,
              ),
              child: RepaintBoundary(
                child: CashFlowMapView(
                  height: null,
                  interactive: false,
                  enableClustering: true,
                  focusUserCity: true,
                  markers: markers,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  overlayBadgeText: geoEntries.isEmpty
                      ? 'Chưa có giao dịch gắn GPS'
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
