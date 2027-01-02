import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/day_label.dart';
import 'package:cash_flow/data/services/template_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/models/transaction_template.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_segmented_control.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/cash_entry_list_item.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_move_list_item.dart';
import 'package:cash_flow/ui/features/transactions/view_models/transactions_view_model.dart';
import 'package:cash_flow/ui/features/transactions/views/transactions_map_screen.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/add_transaction_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/recurring_transaction_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/recurring_transactions_view.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_calendar_view.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_detail_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_filter_sheet.dart';
import 'package:cash_flow/ui/features/transfer/views/transfer_detail_sheet.dart';
import 'package:cash_flow/ui/features/transfer/views/widgets/transfer_list_item.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({
    super.key,
    required this.viewModel,
    this.categoryTagRepository,
    this.templateService,
    this.onOpenDebt,
  });

  final TransactionsViewModel viewModel;
  final CategoryTagRepository? categoryTagRepository;
  final TemplateService? templateService;

  /// Opens the loan with this id.
  final ValueChanged<String>? onOpenDebt;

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
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 280),
        reverseDuration: Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      builder: (_) => RepaintBoundary(
        child: TransactionFilterSheet(
          initialFilter: widget.viewModel.state.filter,
          categoryTagRepository: widget.categoryTagRepository,
          onApply: widget.viewModel.updateFilter,
        ),
      ),
    );
  }

  void _openMapScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TransactionsMapScreen(
          viewModel: widget.viewModel,
          categoryTagRepository: widget.categoryTagRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = AppColors.borderFor(context);

    return Scaffold(
      appBar: CashFlowHeader(
        title: 'Giao dịch',
        subtitle: 'Xem theo ngày, lịch hoặc định kỳ',
        actions: [
          CashFlowHeaderAction(
            icon: LucideIcons.mapPin,
            tooltip: 'Bản đồ chi tiêu',
            onPressed: _openMapScreen,
          ),
          ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, _) {
              final count = widget.viewModel.state.filter.activeCount;
              return CashFlowHeaderAction(
                icon: LucideIcons.slidersHorizontal,
                tooltip: 'Bộ lọc',
                badgeCount: count,
                onPressed: _openFilterSheet,
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final state = widget.viewModel.state;
          final activeMode = switch (state.mode) {
            TransactionsViewMode.calendar => TransactionsViewMode.calendar,
            TransactionsViewMode.recurring => TransactionsViewMode.recurring,
            _ => TransactionsViewMode.list,
          };

          final entries = activeMode == TransactionsViewMode.calendar
              ? state.monthEntries
              : state.filteredEntries;
          final moveCount = activeMode == TransactionsViewMode.calendar
              ? state.monthTransfers.length + state.monthDebtMoves.length
              : state.filteredTransfers.length +
                    state.filteredDebtMoves.length;
          final totalIncome = entries
              .where((e) => !e.isPending && e.type == CashEntryType.income)
              .fold<int>(0, (s, e) => s + e.amount);
          final totalExpense = entries
              .where((e) => !e.isPending && e.type == CashEntryType.expense)
              .fold<int>(0, (s, e) => s + e.amount);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  0,
                ),
                child: Column(
                  children: [
                    AppSegmentedControl<TransactionsViewMode>(
                      selected: activeMode,
                      onChanged: widget.viewModel.setMode,
                      options: const [
                        AppSegmentOption(
                          value: TransactionsViewMode.list,
                          label: 'Theo ngày',
                          icon: LucideIcons.list,
                        ),
                        AppSegmentOption(
                          value: TransactionsViewMode.calendar,
                          label: 'Lịch',
                          icon: LucideIcons.calendar,
                        ),
                        AppSegmentOption(
                          value: TransactionsViewMode.recurring,
                          label: 'Định kỳ',
                          icon: LucideIcons.repeat,
                        ),
                      ],
                    ),
                    if (activeMode != TransactionsViewMode.recurring) ...[
                      const AppGap.xs(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs + 2,
                        ),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: borderColor)),
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: _CompactSummaryCell(
                                  label: 'Thu',
                                  value:
                                      '+${CurrencyFormatter.formatVnd(totalIncome)}',
                                  color: AppColors.incomeFor(context),
                                ),
                              ),
                              VerticalDivider(width: 1, color: borderColor),
                              Expanded(
                                child: _CompactSummaryCell(
                                  label: 'Chi',
                                  value:
                                      '-${CurrencyFormatter.formatVnd(totalExpense)}',
                                  color: AppColors.expenseFor(context),
                                ),
                              ),
                              VerticalDivider(width: 1, color: borderColor),
                              Expanded(
                                child: _CompactSummaryCell(
                                  label: 'Giao dịch',
                                  value: '${entries.length + moveCount}',
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (activeMode != TransactionsViewMode.recurring &&
                  (!state.filter.isDefault ||
                      (state.monthFilterEnabled &&
                          activeMode != TransactionsViewMode.calendar)))
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.xs,
                    AppSpacing.sm,
                    0,
                  ),
                  child: Row(
                    children: [
                      if (state.monthFilterEnabled &&
                          activeMode != TransactionsViewMode.calendar) ...[
                        InputChip(
                          avatar: const Icon(LucideIcons.calendar, size: 14),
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
                  duration: AppDurations.normal,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.025),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: switch (activeMode) {
                    TransactionsViewMode.calendar => TransactionCalendarView(
                      key: const ValueKey('tx-calendar'),
                      focusedMonth: state.focusedMonth,
                      selectedDay: state.selectedDay,
                      entries: state.monthEntries,
                      transfers: state.monthTransfers,
                      debtMoves: state.monthDebtMoves,
                      onTapDebt: _openDebt,
                      onTapTransfer: _openTransferDetail,
                      onDeleteTransfer: widget.viewModel.deleteTransfer,
                      onSelectDay: widget.viewModel.selectDay,
                      onChangeMonth: widget.viewModel.changeMonth,
                      onPickMonth: widget.viewModel.setFocusedMonth,
                      onTapEntry: (entry) => _openDetailSheet(context, entry),
                      onDeleteEntry: widget.viewModel.deleteEntry,
                    ),
                    TransactionsViewMode.recurring => RecurringTransactionsView(
                      key: const ValueKey('tx-recurring'),
                      templateService: widget.templateService,
                      onCreateRecurring: _openCreateRecurringSheet,
                      onEditRecurring: (t) =>
                          _openCreateRecurringSheet(initialTemplate: t),
                      onRunNow: _runRecurringNow,
                    ),
                    _ => _DailyGroupedList(
                      key: const ValueKey('tx-list'),
                      grouped: state.groupedByDay,
                      showMonthHeaders: !state.monthFilterEnabled,
                      filterCount: state.filter.activeCount,
                      onOpenFilter: _openFilterSheet,
                      onRefresh: widget.viewModel.load,
                      onTapEntry: (entry) => _openDetailSheet(context, entry),
                      onDelete: widget.viewModel.deleteEntry,
                      onTapDebt: _openDebt,
                      onTapTransfer: _openTransferDetail,
                      onDeleteTransfer: widget.viewModel.deleteTransfer,
                    ),
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openCreateRecurringSheet({TransactionTemplate? initialTemplate}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => RecurringTransactionSheet(
        templateService: widget.templateService,
        categoryTagRepository: widget.categoryTagRepository,
        initialTemplate: initialTemplate,
        onRecordFirstEntry: widget.viewModel.addEntry,
      ),
    );
  }

  Future<void> _runRecurringNow(TransactionTemplate template) async {
    final now = DateTime.now();
    await widget.viewModel.addEntry(
      CashEntry(
        id: 'rec-manual-${now.microsecondsSinceEpoch}',
        title: template.title,
        amount: template.amount,
        type: template.type,
        category: template.category,
        occurredAt: now,
        walletName: template.walletName,
        note: template.note ?? 'Giao dịch định kỳ (${template.frequency.label})',
        source: CashEntrySource.manual,
      ),
    );
    await widget.templateService?.saveTemplate(
      template.copyWith(lastRunAt: now),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã ghi "${template.title}" vào giao dịch')),
    );
  }

  void _openDebt(DebtMove move) => widget.onOpenDebt?.call(move.debt.id);

  void _openTransferDetail(WalletTransfer transfer) => showTransferDetail(
    context,
    transfer: transfer,
    onDelete: () => widget.viewModel.deleteTransfer(transfer.id),
  );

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

class _CompactSummaryCell extends StatelessWidget {
  const _CompactSummaryCell({
    required this.label,
    required this.value,
    required this.color,
  });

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
            child: Text(
              label,
              maxLines: 1,
              style: textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyGroupedList extends StatefulWidget {
  const _DailyGroupedList({
    super.key,
    required this.grouped,
    required this.showMonthHeaders,
    required this.filterCount,
    required this.onOpenFilter,
    required this.onRefresh,
    required this.onTapEntry,
    required this.onDelete,
    required this.onTapDebt,
    required this.onTapTransfer,
    required this.onDeleteTransfer,
  });

  final Map<DateTime, List<LedgerItem>> grouped;
  final bool showMonthHeaders;
  final int filterCount;
  final VoidCallback onOpenFilter;
  final Future<void> Function() onRefresh;
  final ValueChanged<CashEntry> onTapEntry;
  final ValueChanged<String> onDelete;
  final ValueChanged<DebtMove> onTapDebt;
  final ValueChanged<WalletTransfer> onTapTransfer;
  final ValueChanged<String> onDeleteTransfer;

  @override
  State<_DailyGroupedList> createState() => _DailyGroupedListState();
}

class _DailyGroupedListState extends State<_DailyGroupedList> {
  final Set<DateTime> _collapsedDays = <DateTime>{};

  Map<DateTime, List<LedgerItem>>? _indexedGroups;
  List<({int dayIndex, LedgerItem? item, bool last})> _rows = const [];
  List<DateTime> _days = const [];

  void _indexRows() {
    if (identical(_indexedGroups, widget.grouped)) return;
    _indexedGroups = widget.grouped;
    _days = widget.grouped.keys.toList(growable: false);
    _rows = [
      for (final (index, day) in _days.indexed) ...[
        (dayIndex: index, item: null, last: false),
        if (!_collapsedDays.contains(day))
          for (final (row, item) in widget.grouped[day]!.indexed)
            (
              dayIndex: index,
              item: item,
              last: row == widget.grouped[day]!.length - 1,
            ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (widget.grouped.isEmpty) {
      return RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: AppSpacing.xl),
            EmptyState(
              pose: OcPose.emptyTransactions,
              title: 'Chưa có giao dịch phù hợp',
              subtitle: 'Thử đổi bộ lọc hoặc bấm Thêm để ghi khoản mới',
            ),
          ],
        ),
      );
    }

    final borderColor = AppColors.borderFor(context);
    final softBg = AppColors.softSurfaceFor(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    _indexRows();
    final days = _days;

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.sm,
          88,
        ),
        itemCount: _rows.length,
        itemBuilder: (context, rowIndex) {
          final row = _rows[rowIndex];
          final index = row.dayIndex;
          final day = days[index];
          final transfer = row.item?.transfer;
          if (transfer != null) {
            return Padding(
              key: ValueKey(transfer.id),
              padding: const EdgeInsets.only(
                left: AppSpacing.md,
                right: AppSpacing.sm,
              ),
              child: TransferListItem(
                transfer: transfer,
                showBottomDivider: !row.last,
                onTap: () => widget.onTapTransfer(transfer),
                onDelete: () => widget.onDeleteTransfer(transfer.id),
              ),
            );
          }
          final debt = row.item?.debt;
          if (debt != null) {
            return Padding(
              key: ValueKey(debt.id),
              padding: const EdgeInsets.only(
                left: AppSpacing.md,
                right: AppSpacing.sm,
              ),
              child: DebtMoveListItem(
                move: debt,
                showBottomDivider: !row.last,
                onTap: () => widget.onTapDebt(debt),
              ),
            );
          }
          final entry = row.item?.entry;
          if (entry != null) {
            return Padding(
              key: ValueKey(entry.id),
              padding: const EdgeInsets.only(
                left: AppSpacing.md,
                right: AppSpacing.sm,
              ),
              child: CashEntryListItem(
                entry: entry,
                showTimeInsteadOfDate: true,
                showBottomDivider: !row.last,
                onTap: () => widget.onTapEntry(entry),
                onDelete: () => widget.onDelete(entry.id),
              ),
            );
          }
          final items = widget.grouped[day]!;
          final dayNet = items
              .map((item) => item.entry)
              .nonNulls
              .where((entry) => !entry.isPending)
              .fold<int>(0, (sum, entry) => sum + entry.signedAmount);
          final netPrefix = dayNet > 0 ? '+' : '';
          final netColor = dayNet >= 0
              ? AppColors.incomeFor(context)
              : AppColors.expenseFor(context);
          final now = DateTime.now();
          final isToday =
              day.year == now.year &&
              day.month == now.month &&
              day.day == now.day;
          final showMonthHeader =
              widget.showMonthHeaders &&
              (index == 0 ||
                  days[index - 1].month != day.month ||
                  days[index - 1].year != day.year);
          final isCollapsed = _collapsedDays.contains(day);

          return Column(
            key: ValueKey(day),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showMonthHeader)
                Padding(
                  padding: EdgeInsets.only(
                    top: index == 0 ? AppSpacing.xs : AppSpacing.md,
                    bottom: AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 160),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs + 2,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: AppRadius.chip,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.calendar,
                                size: 12,
                                color: scheme.onPrimary,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Tháng ${day.month}/${day.year}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: scheme.onPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(child: Divider(height: 1, color: borderColor)),
                      const SizedBox(width: AppSpacing.xs),
                      InkWell(
                        onTap: widget.onOpenFilter,
                        borderRadius: AppRadius.chip,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs + 2,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: widget.filterCount > 0
                                ? AppColors.gold
                                : softBg,
                            borderRadius: AppRadius.chip,
                            border: Border.all(
                              color: widget.filterCount > 0
                                  ? scheme.primary
                                  : borderColor,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.slidersHorizontal,
                                size: 12,
                                color: widget.filterCount > 0
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.filterCount > 0
                                    ? 'Lọc (${widget.filterCount})'
                                    : 'Lọc',
                                style: textTheme.labelSmall?.copyWith(
                                  color: widget.filterCount > 0
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              // Timeline Date Block Header (tap to collapse/expand)
              Padding(
                padding: EdgeInsets.only(
                  top: showMonthHeader
                      ? 0
                      : (index == 0 ? AppSpacing.xs : AppSpacing.md),
                ),
                child: Material(
                  color: softBg,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    onTap: () {
                      setState(() {
                        _indexedGroups = null;
                        if (isCollapsed) {
                          _collapsedDays.remove(day);
                        } else {
                          _collapsedDays.add(day);
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: isToday
                              ? scheme.primary
                              : borderColor,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: scheme.surface,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: isToday
                                    ? scheme.primary
                                    : borderColor,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppRadius.md - 1,
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    height: 13,
                                    alignment: Alignment.center,
                                    color: isToday
                                        ? scheme.primary
                                        : AppColors.goldSoft,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'T${day.month}',
                                        style: TextStyle(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.4,
                                          height: 1.0,
                                          color: isToday
                                              ? scheme.onPrimary
                                              : scheme.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Center(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          day.day.toString().padLeft(2, '0'),
                                          style: textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            height: 1.0,
                                            color: isToday
                                                ? scheme.primary
                                                : scheme.onSurface,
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
                          ),
                          const AppGap.sm(),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  dayLabel(day),
                                  style: textTheme.labelMedium?.copyWith(
                                    color: scheme.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year} · ${items.length} khoản',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const AppGap.xs(),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.sizeOf(context).width * 0.40,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                '$netPrefix${CurrencyFormatter.formatVnd(dayNet)}',
                                maxLines: 1,
                                style: textTheme.labelLarge?.copyWith(
                                  color: netColor,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          AnimatedRotation(
                            turns: isCollapsed ? -0.25 : 0,
                            duration: AppDurations.fast,
                            curve: Curves.easeOutCubic,
                            child: Icon(
                              LucideIcons.chevronDown,
                              size: 16,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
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
