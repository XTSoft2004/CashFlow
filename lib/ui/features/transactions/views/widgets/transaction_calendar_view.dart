import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/molecules/app_dialog.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/cash_entry_list_item.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_move_list_item.dart';
import 'package:cash_flow/ui/features/transactions/view_models/transactions_view_model.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/calendar_day_cell.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/calendar_day_header.dart';
import 'package:cash_flow/ui/features/transfer/views/widgets/transfer_list_item.dart';

/// Month grid with the selected day's ledger right under it.
class TransactionCalendarView extends StatefulWidget {
  const TransactionCalendarView({
    super.key,
    required this.focusedMonth,
    required this.selectedDay,
    required this.entries,
    required this.onSelectDay,
    required this.onChangeMonth,
    required this.onDeleteEntry,
    required this.transfers,
    required this.onTapTransfer,
    required this.onDeleteTransfer,
    required this.debtMoves,
    required this.onTapDebt,
    this.onPickMonth,
    this.onTapEntry,
  });

  final DateTime focusedMonth;
  final DateTime? selectedDay;
  final List<CashEntry> entries;
  final ValueChanged<DateTime?> onSelectDay;
  final ValueChanged<int> onChangeMonth;
  final ValueChanged<DateTime>? onPickMonth;
  final ValueChanged<String> onDeleteEntry;
  final List<WalletTransfer> transfers;
  final ValueChanged<WalletTransfer> onTapTransfer;
  final ValueChanged<String> onDeleteTransfer;
  final List<DebtMove> debtMoves;
  final ValueChanged<DebtMove> onTapDebt;
  final ValueChanged<CashEntry>? onTapEntry;

  @override
  State<TransactionCalendarView> createState() =>
      _TransactionCalendarViewState();
}

class _TransactionCalendarViewState extends State<TransactionCalendarView> {
  static const int _baseYear = 2000;

  late final PageController _pageController;
  late int _lastReportedPage;

  final GlobalKey _dayHeaderKey = GlobalKey();

  int _pageForMonth(DateTime m) => (m.year - _baseYear) * 12 + (m.month - 1);

  DateTime _monthForPage(int page) =>
      DateTime(_baseYear + page ~/ 12, (page % 12) + 1);

  @override
  void initState() {
    super.initState();
    _lastReportedPage = _pageForMonth(widget.focusedMonth);
    _pageController = PageController(initialPage: _lastReportedPage);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant TransactionCalendarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newKey = _pageForMonth(widget.focusedMonth);
    if (newKey != _lastReportedPage && _pageController.hasClients) {
      final distance = (newKey - _lastReportedPage).abs();
      _lastReportedPage = newKey;
      if (distance <= 2) {
        _pageController.animateToPage(
          newKey,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      } else {
        _pageController.jumpToPage(newKey);
      }
    }
  }

  void _triggerMonthChange(int delta) {
    if (delta == 0) return;
    widget.onChangeMonth(delta);
  }

  Future<void> _openMonthPicker(BuildContext context) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => _MonthYearPickerDialog(initialMonth: widget.focusedMonth),
    );
    if (picked != null) {
      widget.onPickMonth?.call(picked);
    }
  }

  /// The tapped day; before any tap, today or the month's latest active day.
  DateTime? get _shownDay {
    final month = widget.focusedMonth;
    bool inMonth(DateTime? d) =>
        d != null && d.year == month.year && d.month == month.month;
    if (inMonth(widget.selectedDay)) return widget.selectedDay;
    final now = DateTime.now();
    if (inMonth(now)) return now;
    final days = [
      if (widget.entries.isNotEmpty) widget.entries.first.occurredAt,
      if (widget.transfers.isNotEmpty) widget.transfers.first.occurredAt,
      if (widget.debtMoves.isNotEmpty) widget.debtMoves.first.occurredAt,
    ]..sort();
    return days.lastOrNull;
  }

  void _selectDay(DateTime day) {
    widget.onSelectDay(day);
    // On a short screen the ledger starts below the fold: bring it into view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final header = _dayHeaderKey.currentContext;
      if (header == null || !header.mounted) return;
      Scrollable.ensureVisible(
        header,
        duration: AppDurations.normal,
        curve: Curves.easeOutCubic,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  bool _onPageSettled(ScrollEndNotification notification) {
    if (notification.depth != 0 || !_pageController.hasClients) return false;
    final page = _pageController.page?.round() ?? _lastReportedPage;
    if (page != _lastReportedPage) {
      final delta = page - _lastReportedPage;
      _lastReportedPage = page;
      widget.onChangeMonth(delta);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final month = widget.focusedMonth;
    final now = DateTime.now();
    final shownDay = _shownDay;
    final entriesByDay = <int, List<CashEntry>>{};
    for (final e in widget.entries) {
      entriesByDay.putIfAbsent(e.occurredAt.day, () => []).add(e);
    }
    final transfersByDay = <int, List<WalletTransfer>>{};
    for (final t in widget.transfers) {
      transfersByDay.putIfAbsent(t.occurredAt.day, () => []).add(t);
    }
    final debtsByDay = <int, List<DebtMove>>{};
    for (final m in widget.debtMoves) {
      debtsByDay.putIfAbsent(m.occurredAt.day, () => []).add(m);
    }
    final dayEntries = entriesByDay[shownDay?.day] ?? const <CashEntry>[];
    final items = mergeLedger(
      dayEntries,
      transfersByDay[shownDay?.day] ?? const [],
      debtsByDay[shownDay?.day] ?? const [],
    );
    final totals = dayTotals(dayEntries);
    final cellHeight =
        56 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    final rows = _MonthGrid.rowsIn(month);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.md,
          ),
          sliver: SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.lightCard,
                borderRadius: AppRadius.card,
                border: Border.all(
                  color: AppColors.ink,
                  width: AppStroke.carved,
                ),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        _MonthNavButton(
                          icon: LucideIcons.chevronLeft,
                          tooltip: 'Tháng trước',
                          onTap: () => _triggerMonthChange(-1),
                        ),
                        Expanded(
                          flex: 2,
                          child: _MonthTitle(
                            month: month,
                            onTap: widget.onPickMonth == null
                                ? null
                                : () => _openMonthPicker(context),
                          ),
                        ),
                        if (widget.onPickMonth != null &&
                            (month.year != now.year ||
                                month.month != now.month))
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => widget.onPickMonth!(
                                  DateTime(now.year, now.month),
                                ),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text('Hôm nay'),
                              ),
                            ),
                          ),
                        _MonthNavButton(
                          icon: LucideIcons.chevronRight,
                          tooltip: 'Tháng sau',
                          onTap: () => _triggerMonthChange(1),
                        ),
                      ],
                    ),
                  ),
                  const AppGap.sm(),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                    child: _WeekdayHeader(),
                  ),
                  const AppGap.xxs(),
                  AnimatedContainer(
                    duration: AppDurations.normal,
                    curve: Curves.easeOutCubic,
                    height:
                        rows * cellHeight + (rows - 1) * _MonthGrid.spacing,
                    child: NotificationListener<ScrollEndNotification>(
                      onNotification: _onPageSettled,
                      child: PageView.builder(
                        controller: _pageController,
                        itemBuilder: (context, page) {
                          final pageMonth = _monthForPage(page);
                          final isFocused =
                              page == _pageForMonth(widget.focusedMonth);
                          return _MonthGrid(
                            month: pageMonth,
                            cellHeight: cellHeight,
                            entriesByDay: isFocused ? entriesByDay : const {},
                            transfersByDay: isFocused
                                ? transfersByDay
                                : const {},
                            debtsByDay: isFocused ? debtsByDay : const {},
                            selectedDay: isFocused ? shownDay?.day : null,
                            onSelectDay: _selectDay,
                          );
                        },
                      ),
                    ),
                  ),
                  const AppGap.sm(),
                  const CalendarLegend(),
                ],
              ),
            ),
          ),
        ),
        if (shownDay != null)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            sliver: SliverToBoxAdapter(
              child: CalendarDayHeader(
                key: _dayHeaderKey,
                day: shownDay,
                itemCount: items.length,
                income: totals.income,
                expense: totals.expense,
              ),
            ),
          ),
        if (items.isEmpty)
          SliverToBoxAdapter(
            child: _EmptyDay(
              message: shownDay == null
                  ? 'Tháng này chưa có khoản nào'
                  : 'Ngày này chưa có khoản nào',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final (:entry, :transfer, :debt) = items[index];
                final showDivider = index < items.length - 1;
                if (transfer != null) {
                  return TransferListItem(
                    key: ValueKey(transfer.id),
                    transfer: transfer,
                    showBottomDivider: showDivider,
                    onTap: () => widget.onTapTransfer(transfer),
                    onDelete: () => widget.onDeleteTransfer(transfer.id),
                  );
                }
                if (debt != null) {
                  return DebtMoveListItem(
                    key: ValueKey(debt.id),
                    move: debt,
                    showBottomDivider: showDivider,
                    onTap: () => widget.onTapDebt(debt),
                  );
                }
                return CashEntryListItem(
                  key: ValueKey(entry!.id),
                  entry: entry,
                  showTimeInsteadOfDate: true,
                  showBottomDivider: showDivider,
                  onTap: () => widget.onTapEntry?.call(entry),
                  onDelete: () => widget.onDeleteEntry(entry.id),
                );
              },
            ),
          ),
        // Clears the shell's raised add button.
        const SliverToBoxAdapter(child: SizedBox(height: 88)),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.cellHeight,
    required this.entriesByDay,
    required this.transfersByDay,
    required this.debtsByDay,
    required this.selectedDay,
    required this.onSelectDay,
  });

  static const double spacing = AppSpacing.xxs;

  static int _leading(DateTime month) =>
      DateTime(month.year, month.month).weekday - 1;

  static int rowsIn(DateTime month) =>
      ((_leading(month) + DateUtils.getDaysInMonth(month.year, month.month)) /
              7)
          .ceil();

  final DateTime month;
  final double cellHeight;
  final Map<int, List<CashEntry>> entriesByDay;
  final Map<int, List<WalletTransfer>> transfersByDay;
  final Map<int, List<DebtMove>> debtsByDay;
  final int? selectedDay;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final leading = _leading(month);
    final now = DateTime.now();
    final isCurrentMonth = now.year == month.year && now.month == month.month;
    return RepaintBoundary(
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7,
          mainAxisSpacing: spacing,
          crossAxisSpacing: spacing,
          mainAxisExtent: cellHeight,
        ),
        itemCount:
            leading + DateUtils.getDaysInMonth(month.year, month.month),
        itemBuilder: (context, index) {
          if (index < leading) return const SizedBox.shrink();
          final day = index - leading + 1;
          return CalendarDayCell(
            day: day,
            entries: entriesByDay[day] ?? const [],
            transferCount: transfersByDay[day]?.length ?? 0,
            debtCount: debtsByDay[day]?.length ?? 0,
            isSelected: selectedDay == day,
            isToday: isCurrentMonth && now.day == day,
            onTap: () => onSelectDay(DateTime(month.year, month.month, day)),
          );
        },
      ),
    );
  }
}

class _MonthTitle extends StatelessWidget {
  const _MonthTitle({required this.month, required this.onTap});

  final DateTime month;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: AppRadius.chip,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            Text(
              'Tháng ${month.month}/${month.year}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (onTap != null) ...[
              const AppGap.xxs(),
              const Icon(LucideIcons.chevronDown, size: 16),
            ],
          ],
        ),
      ),
    ),
  );
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const OcMascot(OcPose.emptyDay, size: 112),
      Text(
        message,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );
}

class _MonthNavButton extends StatelessWidget {
  const _MonthNavButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.softSurfaceFor(context),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.borderFor(context)),
          ),
          child: Icon(icon, size: 17),
        ),
      ),
    );
  }
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader();

  static const _labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: _labels
          .map(
            (l) => Expanded(
              child: Center(
                child: Text(
                  l,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _MonthYearPickerDialog extends StatefulWidget {
  const _MonthYearPickerDialog({required this.initialMonth});

  final DateTime initialMonth;

  @override
  State<_MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<_MonthYearPickerDialog> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.initialMonth.year;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppDialog(
      title: 'Chọn tháng & năm',
      icon: LucideIcons.calendar,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => setState(() => _year--),
                icon: const Icon(LucideIcons.chevronLeft, size: 18),
              ),
              Text(
                'Năm $_year',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              IconButton(
                onPressed: () => setState(() => _year++),
                icon: const Icon(LucideIcons.chevronRight, size: 18),
              ),
            ],
          ),
          const AppGap.xs(),
          SizedBox(
            width: 280,
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 12,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.1,
              ),
              itemBuilder: (context, idx) {
                final month = idx + 1;
                final isSelected = _year == widget.initialMonth.year &&
                    month == widget.initialMonth.month;
                return InkWell(
                  onTap: () => Navigator.of(context).pop(DateTime(_year, month)),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? scheme.primary
                          : AppColors.softSurfaceFor(context),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: isSelected
                            ? scheme.primary
                            : AppColors.borderFor(context),
                      ),
                    ),
                    child: Text(
                      'Tháng $month',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: isSelected
                                ? scheme.onPrimary
                                : scheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
