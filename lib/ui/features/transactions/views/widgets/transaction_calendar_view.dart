import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_dialog.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/cash_entry_list_item.dart';

/// Editorial monthly calendar view with interactive directional swipe,
/// spending-tier heatmap cells, photo tiles, interactive tier filter,
/// and a detailed selected-day ledger sheet.
class TransactionCalendarView extends StatefulWidget {
  const TransactionCalendarView({
    super.key,
    required this.focusedMonth,
    required this.selectedDay,
    required this.entries,
    required this.onSelectDay,
    required this.onChangeMonth,
    required this.onDeleteEntry,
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
  final ValueChanged<CashEntry>? onTapEntry;

  @override
  State<TransactionCalendarView> createState() =>
      _TransactionCalendarViewState();
}

class _TransactionCalendarViewState extends State<TransactionCalendarView> {
  static const int _baseYear = 2000;

  late final PageController _pageController;
  late int _lastReportedPage;
  int _slideDirection = 1;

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
    final oldKey = _pageForMonth(oldWidget.focusedMonth);
    final newKey = _pageForMonth(widget.focusedMonth);
    if (newKey != oldKey) {
      _slideDirection = newKey > oldKey ? 1 : -1;
    }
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
    setState(() {
      _slideDirection = delta > 0 ? 1 : -1;
    });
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

  Future<void> _openDayTransactionsSheet(
    BuildContext context,
    DateTime date,
    List<CashEntry> dayEntries,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (sheetCtx) {
        final dayIncome = dayEntries
            .where((e) => e.type == CashEntryType.income)
            .fold<int>(0, (s, e) => s + e.amount);
        final dayExpense = dayEntries
            .where((e) => e.type == CashEntryType.expense)
            .fold<int>(0, (s, e) => s + e.amount);
        final dayNet = dayIncome - dayExpense;
        final netPrefix = dayNet > 0 ? '+' : '';

        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.80,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CashFlowSheetHeader(
                  title: 'Ngày ${date.day}/${date.month}/${date.year}',
                  subtitle: dayEntries.isEmpty
                      ? 'Không có giao dịch'
                      : '${dayEntries.length} khoản · $netPrefix${CurrencyFormatter.formatVnd(dayNet)}',
                ),
                if (dayEntries.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _DaySheetMiniStat(
                            label: 'Thu',
                            value: '+${CurrencyFormatter.formatVnd(dayIncome)}',
                            color: AppColors.incomeFor(sheetCtx),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: _DaySheetMiniStat(
                            label: 'Chi',
                            value:
                                '-${CurrencyFormatter.formatVnd(dayExpense)}',
                            color: AppColors.expenseFor(sheetCtx),
                          ),
                        ),
                      ],
                    ),
                  ),
                Flexible(
                  child: dayEntries.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.calendarOff,
                                size: 28,
                                color: Theme.of(
                                  sheetCtx,
                                ).colorScheme.onSurfaceVariant,
                              ),
                              const AppGap.xs(),
                              Text(
                                'Không có giao dịch nào trong ngày này',
                                style: Theme.of(sheetCtx)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        sheetCtx,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          itemCount: dayEntries.length,
                          itemBuilder: (_, idx) {
                            final e = dayEntries[idx];
                            return CashEntryListItem(
                              key: ValueKey(e.id),
                              entry: e,
                              showTimeInsteadOfDate: true,
                              showBottomDivider: idx < dayEntries.length - 1,
                              onTap: widget.onTapEntry == null
                                  ? null
                                  : () {
                                      Navigator.of(sheetCtx).pop();
                                      widget.onTapEntry!(e);
                                    },
                              onDelete: () {
                                widget.onDeleteEntry(e.id);
                                Navigator.of(sheetCtx).pop();
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final focusedMonth = widget.focusedMonth;
    final selectedDay = widget.selectedDay;
    final textTheme = Theme.of(context).textTheme;
    final borderColor = AppColors.borderFor(context);
    final softBg = AppColors.softSurfaceFor(context);
    final now = DateTime.now();
    final isCurrentMonth =
        focusedMonth.year == now.year && focusedMonth.month == now.month;

    final isLight = Theme.of(context).brightness == Brightness.light;
    final scheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
        final availableForGrid = constraints.maxHeight - 122.0;
        final needsScroll = isLargeText || availableForGrid < 240.0;
        final gridHeight = needsScroll ? 342.0 : availableForGrid;

        Widget buildMonthPage(DateTime pageMonth) {
          final daysInMonth = DateUtils.getDaysInMonth(
            pageMonth.year,
            pageMonth.month,
          );
          final firstWeekday =
              DateTime(pageMonth.year, pageMonth.month, 1).weekday;
          final leadingEmpty = firstWeekday - 1;
          final totalCells = leadingEmpty + daysInMonth;
          final rowCount = (totalCells / 7).ceil();
          final entriesByDay = <int, List<CashEntry>>{};
          for (final e in widget.entries) {
            if (e.occurredAt.year == pageMonth.year &&
                e.occurredAt.month == pageMonth.month) {
              entriesByDay.putIfAbsent(e.occurredAt.day, () => []).add(e);
            }
          }

          final rawExtent = rowCount > 0
              ? (gridHeight - (rowCount - 1) * 6) / rowCount
              : 56.0;
          final cellExtent = needsScroll
              ? 52.0
              : rawExtent.clamp(44.0, 82.0);

          return RepaintBoundary(
            child: GridView.builder(
              key: ValueKey('${pageMonth.year}-${pageMonth.month}'),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                mainAxisExtent: cellExtent,
              ),
              itemCount: rowCount * 7,
              itemBuilder: (context, index) {
                if (index < leadingEmpty || index >= totalCells) {
                  return const SizedBox.shrink();
                }
                final dayNum = index - leadingEmpty + 1;
                final date = DateTime(pageMonth.year, pageMonth.month, dayNum);
                final dayEntries = entriesByDay[dayNum] ?? const <CashEntry>[];
                final isSelected = selectedDay != null &&
                    selectedDay.year == date.year &&
                    selectedDay.month == date.month &&
                    selectedDay.day == date.day;
                final isToday = now.year == date.year &&
                    now.month == date.month &&
                    now.day == date.day;

                return _CalendarDayCell(
                  dayNumber: dayNum,
                  dayEntries: dayEntries,
                  isSelected: isSelected,
                  isToday: isToday,
                  onTap: () {
                    widget.onSelectDay(date);
                    _openDayTransactionsSheet(context, date, dayEntries);
                  },
                );
              },
            ),
          );
        }

        final calendarCard = Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
          decoration: BoxDecoration(
            color: isLight ? Colors.white : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isLight ? 0.04 : 0.18),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Month navigation bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                ),
                child: Row(
                  children: [
                  _MonthNavButton(
                    icon: LucideIcons.chevronLeft,
                    tooltip: 'Tháng trước',
                    onTap: () => _triggerMonthChange(-1),
                  ),
                  Expanded(
                    child: Center(
                      child: InkWell(
                        onTap: widget.onPickMonth == null
                            ? null
                            : () => _openMonthPicker(context),
                        borderRadius: AppRadius.chip,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: softBg,
                            borderRadius: AppRadius.chip,
                            border: Border.all(color: borderColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: AnimatedSwitcher(
                                  duration: AppDurations.fast,
                                  transitionBuilder: (child, anim) =>
                                      FadeTransition(
                                    opacity: anim,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: Offset(
                                          0,
                                          0.25 * _slideDirection,
                                        ),
                                        end: Offset.zero,
                                      ).animate(anim),
                                      child: child,
                                    ),
                                  ),
                                  child: FittedBox(
                                    key: ValueKey(
                                      'title-${focusedMonth.year}-${focusedMonth.month}',
                                    ),
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Tháng ${focusedMonth.month}/${focusedMonth.year}',
                                      maxLines: 1,
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (widget.onPickMonth != null) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  LucideIcons.chevronDown,
                                  size: 15,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!isCurrentMonth && widget.onPickMonth != null) ...[
                    TextButton(
                      onPressed: () =>
                          widget.onPickMonth!(DateTime(now.year, now.month)),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: 6,
                        ),
                      ),
                      child: const Text('Hôm nay'),
                    ),
                    const SizedBox(width: 2),
                  ],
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
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm + 2),
                child: _WeekdayHeader(),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: gridHeight,
                child: NotificationListener<ScrollEndNotification>(
                  onNotification: (notification) {
                    if (notification.depth != 0 || !_pageController.hasClients) {
                      return false;
                    }
                    final settledPage =
                        _pageController.page?.round() ?? _lastReportedPage;
                    if (settledPage != _lastReportedPage) {
                      final delta = settledPage - _lastReportedPage;
                      _lastReportedPage = settledPage;
                      setState(() {
                        _slideDirection = delta > 0 ? 1 : -1;
                      });
                      widget.onChangeMonth(delta);
                    }
                    return false;
                  },
                  child: PageView.builder(
                    controller: _pageController,
                    physics: const BouncingScrollPhysics(
                      parent: PageScrollPhysics(),
                    ),
                    itemBuilder: (context, page) => Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm + 2,
                      ),
                      child: buildMonthPage(_monthForPage(page)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

        if (needsScroll) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: calendarCard,
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: SizedBox(
            width: double.infinity,
            child: calendarCard,
          ),
        );
      },
    );
  }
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
          width: 34,
          height: 34,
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

class _CalendarDayCell extends StatefulWidget {
  const _CalendarDayCell({
    required this.dayNumber,
    required this.dayEntries,
    required this.isSelected,
    required this.isToday,
    required this.onTap,
  });

  final int dayNumber;
  final List<CashEntry> dayEntries;
  final bool isSelected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  State<_CalendarDayCell> createState() => _CalendarDayCellState();
}

class _CalendarDayCellState extends State<_CalendarDayCell> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final dayEntries = widget.dayEntries;
    final hasEntries = dayEntries.isNotEmpty;
    final firstPhotoPath = dayEntries
        .expand((e) => e.photoPaths)
        .cast<String?>()
        .firstWhere((_) => true, orElse: () => null);
    final hasPhoto = firstPhotoPath != null;
    final hasLocalPhoto =
        hasPhoto && !kIsWeb && !firstPhotoPath.startsWith('receipt_');
    final totalExpense = dayEntries
        .where((e) => e.type == CashEntryType.expense)
        .fold(0, (s, e) => s + e.amount);
    final totalIncome = dayEntries
        .where((e) => e.type == CashEntryType.income)
        .fold(0, (s, e) => s + e.amount);

    Color bgColor;
    if (totalExpense >= 500000) {
      bgColor = isLight ? const Color(0xFFFAD2D6) : const Color(0xFF3E1F25);
    } else if (totalExpense >= 100000) {
      bgColor = isLight ? const Color(0xFFFCE4CA) : const Color(0xFF3D2B1B);
    } else if (totalExpense > 0) {
      bgColor = isLight ? const Color(0xFFD5EAD1) : const Color(0xFF1A3528);
    } else if (totalIncome > 0) {
      bgColor = isLight ? const Color(0xFFD3F0E3) : const Color(0xFF17382D);
    } else {
      bgColor = isLight ? const Color(0xFFF5F6F4) : AppColors.darkSoftSurface;
    }

    final borderColor = widget.isSelected
        ? scheme.primary
        : widget.isToday
            ? scheme.primary.withValues(alpha: 0.75)
            : Colors.transparent;

    final badgeText = totalExpense > 0
        ? _compactVnd(totalExpense)
        : (totalIncome > 0 ? '+${_compactVnd(totalIncome)}' : null);

    final targetScale = _pressed
        ? 0.91
        : (widget.isSelected ? 1.03 : 1.0);

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: 'Ngày ${widget.dayNumber}, ${dayEntries.length} giao dịch',
      child: AnimatedScale(
        scale: targetScale,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutBack,
        child: InkWell(
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Column(
              children: [
                Expanded(
                  child: AnimatedContainer(
                    duration: AppDurations.fast,
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: borderColor,
                        width: widget.isSelected || widget.isToday ? 1.8 : 0.8,
                      ),
                      boxShadow: widget.isSelected
                          ? [
                              BoxShadow(
                                color: scheme.primary.withValues(alpha: 0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md - 1.5),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (hasLocalPhoto) ...[
                            Image.file(
                              File(firstPhotoPath),
                              fit: BoxFit.cover,
                              cacheWidth: 160,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.16),
                                    Colors.black.withValues(alpha: 0.10),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          // White pill badge for amount
                          if (badgeText != null)
                            Positioned(
                              top: 3,
                              right: 3,
                              left: 3,
                              child: Align(
                                alignment: Alignment.topRight,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.94),
                                    borderRadius: AppRadius.chip,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.08,
                                        ),
                                        blurRadius: 3,
                                        offset: const Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      badgeText,
                                      maxLines: 1,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: totalExpense == 0 &&
                                                totalIncome > 0
                                            ? const Color(0xFF15803D)
                                            : const Color(0xFF1A1F1D),
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        height: 1.1,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: 16,
                  child: Center(
                    child: Container(
                      padding: widget.isToday
                          ? const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            )
                          : EdgeInsets.zero,
                      decoration: widget.isToday
                          ? BoxDecoration(
                              color: scheme.primary,
                              borderRadius: AppRadius.chip,
                            )
                          : null,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${widget.dayNumber}',
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            fontWeight: widget.isToday ||
                                    widget.isSelected ||
                                    hasEntries
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: widget.isToday
                                ? scheme.onPrimary
                                : hasEntries
                                    ? scheme.onSurface
                                    : scheme.onSurfaceVariant,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  }

  static String _compactVnd(int amount) {
    final abs = amount.abs();
    if (abs >= 1000000) {
      final m = abs / 1000000;
      return '${m.toStringAsFixed(abs % 1000000 == 0 ? 0 : 1)}tr';
    }
    if (abs >= 1000) {
      return '${(abs / 1000).round()}k';
    }
    return '$absđ';
  }
}

class _DaySheetMiniStat extends StatelessWidget {
  const _DaySheetMiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.softSurfaceFor(context),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ),
        ],
      ),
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
