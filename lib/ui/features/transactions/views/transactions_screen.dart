import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/cash_entry_list_item.dart';
import 'package:cash_flow/ui/features/transactions/view_models/transactions_view_model.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/add_transaction_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_calendar_view.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_detail_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_filter_sheet.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({
    super.key,
    required this.viewModel,
    this.categoryTagRepository,
  });

  final TransactionsViewModel viewModel;
  final CategoryTagRepository? categoryTagRepository;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(widget.viewModel.load);
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => TransactionFilterSheet(
        initialFilter: widget.viewModel.state.filter,
        categoryTagRepository: widget.categoryTagRepository,
        onApply: widget.viewModel.updateFilter,
      ),
    );
  }

  void _openAddSheet() {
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
    return Scaffold(
      appBar: CashFlowHeader(
        title: 'Giao dịch',
        subtitle: 'Nhật ký thu chi theo ngày & lịch',
        actions: [
          ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, _) {
              final count = widget.viewModel.state.filter.activeCount;
              return CashFlowHeaderAction(
                icon: Icons.filter_list_rounded,
                tooltip: 'Bộ lọc',
                badgeCount: count,
                onPressed: _openFilterSheet,
              );
            },
          ),
          CashFlowHeaderAction(
            icon: Icons.add_rounded,
            tooltip: 'Thêm giao dịch',
            highlighted: true,
            onPressed: _openAddSheet,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final state = widget.viewModel.state;
          final activeMode = state.mode == TransactionsViewMode.calendar
              ? TransactionsViewMode.calendar
              : TransactionsViewMode.list;

          final entries = activeMode == TransactionsViewMode.calendar
              ? state.monthEntries
              : state.filteredEntries;
          final totalIncome = entries
              .where((e) => e.type == CashEntryType.income)
              .fold<int>(0, (s, e) => s + e.amount);
          final totalExpense = entries
              .where((e) => e.type == CashEntryType.expense)
              .fold<int>(0, (s, e) => s + e.amount);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.xs,
                ),
                child: Column(
                  children: [
                    _TransactionsModeSwitcher(
                      selected: activeMode,
                      onChanged: widget.viewModel.setMode,
                    ),
                    const AppGap.xs(),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.xs + 2,
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _CompactSummaryCell(
                                icon: Icons.south_west_rounded,
                                label: 'Thu',
                                value:
                                    '+${CurrencyFormatter.formatVnd(totalIncome)}',
                                color: AppColors.incomeFor(context),
                              ),
                            ),
                            VerticalDivider(
                              width: 1,
                              color: Theme.of(context).dividerTheme.color,
                            ),
                            Expanded(
                              child: _CompactSummaryCell(
                                icon: Icons.north_east_rounded,
                                label: 'Chi',
                                value:
                                    '-${CurrencyFormatter.formatVnd(totalExpense)}',
                                color: AppColors.expenseFor(context),
                              ),
                            ),
                            VerticalDivider(
                              width: 1,
                              color: Theme.of(context).dividerTheme.color,
                            ),
                            Expanded(
                              child: _CompactSummaryCell(
                                icon: Icons.receipt_long_rounded,
                                label: 'Số GD',
                                value: '${entries.length}',
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!state.filter.isDefault ||
                  (state.monthFilterEnabled &&
                      activeMode != TransactionsViewMode.calendar))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Row(
                    children: [
                      if (state.monthFilterEnabled &&
                          activeMode != TransactionsViewMode.calendar) ...[
                        InputChip(
                          avatar: const Icon(
                            Icons.calendar_month_rounded,
                            size: 14,
                          ),
                          label: Text(
                            'Tháng ${state.focusedMonth.month}/${state.focusedMonth.year}',
                          ),
                          visualDensity: VisualDensity.compact,
                          onDeleted: widget.viewModel.clearMonthFilter,
                        ),
                        const AppGap.xs(),
                      ],
                      if (!state.filter.isDefault)
                        AppBadge(
                          label: 'Đang lọc (${state.filter.activeCount})',
                        ),
                      const Spacer(),
                      if (!state.filter.isDefault)
                        TextButton(
                          onPressed: widget.viewModel.resetFilter,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Xóa lọc'),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: AppDurations.fast,
                  child: switch (activeMode) {
                    TransactionsViewMode.list => _DailyGroupedList(
                      key: const ValueKey('tx-list'),
                      grouped: state.groupedByDay,
                      onRefresh: widget.viewModel.load,
                      onTapEntry: (entry) => _openDetailSheet(context, entry),
                      onDelete: widget.viewModel.deleteEntry,
                    ),
                    TransactionsViewMode.calendar => TransactionCalendarView(
                      key: const ValueKey('tx-calendar'),
                      focusedMonth: state.focusedMonth,
                      selectedDay: state.selectedDay,
                      entries: state.monthEntries,
                      onSelectDay: widget.viewModel.selectDay,
                      onChangeMonth: widget.viewModel.changeMonth,
                      onPickMonth: widget.viewModel.setFocusedMonth,
                      onTapEntry: (entry) => _openDetailSheet(context, entry),
                      onDeleteEntry: widget.viewModel.deleteEntry,
                    ),
                    TransactionsViewMode.map => const SizedBox.shrink(),
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
  void _openDetailSheet(BuildContext context, CashEntry entry) {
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
            categoryTagRepository: widget.categoryTagRepository,
          ),
        ),
        onDelete: () => widget.viewModel.deleteEntry(entry.id),
      ),
    );
  }
}

class _TransactionsModeSwitcher extends StatelessWidget {
  const _TransactionsModeSwitcher({
    required this.selected,
    required this.onChanged,
  });

  final TransactionsViewMode selected;
  final ValueChanged<TransactionsViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final scheme = Theme.of(context).colorScheme;
    final trackBg =
        isLight ? AppColors.lightSoftSurface : AppColors.darkSoftSurface;
    final activeBg = isLight ? AppColors.lightCard : AppColors.darkCard;
    final borderColor =
        isLight ? AppColors.lightCardBorder : AppColors.darkCardBorder;

    const options = [
      (
        mode: TransactionsViewMode.list,
        label: 'Theo ngày',
        icon: Icons.view_agenda_rounded,
      ),
      (
        mode: TransactionsViewMode.calendar,
        label: 'Lịch',
        icon: Icons.calendar_month_rounded,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: options.map((opt) {
          final isSelected = opt.mode == selected;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(opt.mode),
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: AnimatedContainer(
                duration: AppDurations.fast,
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.xs + 2,
                  horizontal: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? activeBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: isSelected
                        ? scheme.primary.withValues(alpha: 0.35)
                        : Colors.transparent,
                  ),
                  boxShadow: isSelected ? AppShadows.subtle(isLight) : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      opt.icon,
                      size: 16,
                      color: isSelected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        opt.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: isSelected
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _CompactSummaryCell extends StatelessWidget {
  const _CompactSummaryCell({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 12, color: color),
                const SizedBox(width: 4),
                Text(
                  label,
                  maxLines: 1,
                  style: textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyGroupedList extends StatelessWidget {
  const _DailyGroupedList({
    super.key,
    required this.grouped,
    required this.onRefresh,
    required this.onTapEntry,
    required this.onDelete,
  });

  final Map<DateTime, List<CashEntry>> grouped;
  final Future<void> Function() onRefresh;
  final ValueChanged<CashEntry> onTapEntry;
  final ValueChanged<String> onDelete;

  String _formatDayTitle(DateTime day) {
    final now = DateTime.now();
    if (day.year == now.year && day.month == now.month && day.day == now.day) {
      return 'Hôm nay';
    }
    return '${day.day}/${day.month}/${day.year}';
  }

  @override
  Widget build(BuildContext context) {
    if (grouped.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Không có giao dịch phù hợp',
              subtitle: 'Thử thay đổi bộ lọc hoặc thêm giao dịch mới.',
            ),
          ],
        ),
      );
    }

    final days = grouped.keys.toList();
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.md,
        ),
        itemCount: days.length,
        itemBuilder: (context, index) {
          final day = days[index];
          final items = grouped[day]!;
          final dayNet = items.fold<int>(0, (s, e) => s + e.signedAmount);
          final netPrefix = dayNet > 0 ? '+' : '';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.xs,
                  bottom: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest
                                    .withValues(alpha: 0.55),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.sm),
                              ),
                              child: Text(
                                _formatDayTitle(day),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          const AppGap.xs(),
                          Text(
                            '${items.length} GD',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const AppGap.xs(),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (dayNet >= 0
                                    ? AppColors.incomeFor(context)
                                    : AppColors.expenseFor(context))
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Text(
                            '$netPrefix${CurrencyFormatter.formatVnd(dayNet)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: dayNet >= 0
                                      ? AppColors.incomeFor(context)
                                      : AppColors.expenseFor(context),
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ...items.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: CashEntryListItem(
                    key: ValueKey(entry.id),
                    entry: entry,
                    onTap: () => onTapEntry(entry),
                    onDelete: () => onDelete(entry.id),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
