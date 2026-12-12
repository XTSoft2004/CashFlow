import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_map_view.dart';
import 'package:cash_flow/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/balance_summary_card.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/add_transaction_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_detail_sheet.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.viewModel,
    this.categoryTagRepository,
    this.onOpenTransactions,
    this.onOpenAutoSync,
    this.onOpenMap,
  });

  final DashboardViewModel viewModel;
  final CategoryTagRepository? categoryTagRepository;
  final VoidCallback? onOpenTransactions;
  final VoidCallback? onOpenAutoSync;
  final VoidCallback? onOpenMap;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(widget.viewModel.load);
  }

  void _openAddTransactionSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => AddTransactionSheet(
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
        actions: [
          if (widget.onOpenAutoSync != null)
            CashFlowHeaderAction(
              icon: LucideIcons.qrCode,
              tooltip: 'Quét VietQR',
              onPressed: widget.onOpenAutoSync!,
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final state = widget.viewModel.state;

          if (state.isLoading && state.entries.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.errorMessage != null && state.entries.isEmpty) {
            return EmptyState(
              icon: LucideIcons.circleAlert,
              title: 'Không thể tải dữ liệu dòng tiền',
              subtitle: state.errorMessage,
              action: FilledButton(
                onPressed: widget.viewModel.load,
                child: const Text('Thử lại'),
              ),
            );
          }

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm + 4,
                  AppSpacing.xs,
                  AppSpacing.sm + 4,
                  AppSpacing.md + 4,
                ),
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
                    const SizedBox(height: 6),
                    SizedBox(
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
    final borderColor = AppColors.borderFor(context);
    final geoEntries = entries
        .where((e) => e.hasLocation && !e.isPending)
        .toList();

    final markers = geoEntries.map((entry) {
      final isIncome = entry.type == CashEntryType.income;
      return CashFlowMapMarker(
        id: entry.id,
        latitude: entry.latitude!,
        longitude: entry.longitude!,
        title: entry.title,
        snippet: isAmountHidden
            ? null
            : '${isIncome ? '+' : '-'}${CurrencyFormatter.formatCompactVnd(entry.amount)}',
        signedAmount: isAmountHidden ? null : entry.signedAmount,
        photoPath: entry.photoPaths.isNotEmpty ? entry.photoPaths.first : null,
        icon: AppColors.categoryIcon(entry.category),
        color: AppColors.categoryColor(entry.category),
        onTap: () => onSelectEntry(entry),
      );
    }).toList();

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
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
                      Icon(LucideIcons.mapPin, size: 14, color: scheme.primary),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Bản đồ chi tiêu',
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.softSurfaceFor(context),
                              borderRadius: AppRadius.chip,
                            ),
                            child: Text(
                              geoEntries.isEmpty
                                  ? '0 điểm'
                                  : '${geoEntries.length} điểm',
                              maxLines: 1,
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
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
                                'Mở rộng',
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
