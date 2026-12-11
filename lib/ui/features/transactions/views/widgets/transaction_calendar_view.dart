import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/cash_entry_list_item.dart';

/// Monthly calendar view with month/year picker, activity dots, and day filter.
class TransactionCalendarView extends StatelessWidget {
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

  Future<void> _openMonthPicker(BuildContext context) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => _MonthYearPickerDialog(initialMonth: focusedMonth),
    );
    if (picked != null) {
      onPickMonth?.call(picked);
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
        final dayNet = dayEntries.fold<int>(0, (s, e) => s + e.signedAmount);
        final netPrefix = dayNet > 0 ? '+' : '';
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.78,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CashFlowSheetHeader(
                  title: 'Ngày ${date.day}/${date.month}/${date.year}',
                  subtitle: dayEntries.isEmpty
                      ? 'Không có giao dịch'
                      : '${dayEntries.length} giao dịch · $netPrefix${CurrencyFormatter.formatVnd(dayNet)}',
                ),
                Flexible(
                  child: dayEntries.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.event_busy_rounded,
                                size: 32,
                                color: Theme.of(
                                  sheetCtx,
                                ).colorScheme.onSurfaceVariant,
                              ),
                              const AppGap.xs(),
                              Text(
                                'Không có giao dịch nào trong ngày này.',
                                style: Theme.of(sheetCtx).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        sheetCtx,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          itemCount: dayEntries.length,
                          separatorBuilder: (_, _) => const AppGap.xs(),
                          itemBuilder: (_, idx) {
                            final e = dayEntries[idx];
                            return CashEntryListItem(
                              key: ValueKey(e.id),
                              entry: e,
                              onTap: onTapEntry == null
                                  ? null
                                  : () {
                                      Navigator.of(sheetCtx).pop();
                                      onTapEntry!(e);
                                    },
                              onDelete: () {
                                onDeleteEntry(e.id);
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
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final now = DateTime.now();
    final isCurrentMonth =
        focusedMonth.year == now.year && focusedMonth.month == now.month;

    final daysInMonth = DateUtils.getDaysInMonth(
      focusedMonth.year,
      focusedMonth.month,
    );
    final firstWeekday =
        DateTime(focusedMonth.year, focusedMonth.month, 1).weekday;
    final leadingEmpty = firstWeekday - 1;
    final totalCells = leadingEmpty + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    final monthEntries = entries
        .where(
          (e) =>
              e.occurredAt.year == focusedMonth.year &&
              e.occurredAt.month == focusedMonth.month,
        )
        .toList(growable: false);

    final selectedEntries = selectedDay == null
        ? const <CashEntry>[]
        : monthEntries
              .where(
                (e) =>
                    e.occurredAt.year == selectedDay!.year &&
                    e.occurredAt.month == selectedDay!.month &&
                    e.occurredAt.day == selectedDay!.day,
              )
              .toList(growable: false);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
        final minExtent = isLargeText ? 72.0 : 62.0;
        // Fill available viewport height cleanly without overflowing small screens.
        final availableForGrid =
            constraints.maxHeight -
            AppSpacing.xs -
            AppSpacing.md -
            128.0 - // card padding + month header + weekday row + hint bar
            (rowCount - 1) * 6;
        final computedExtent =
            rowCount > 0 ? (availableForGrid / rowCount) : minExtent;
        final cellExtent =
            computedExtent > minExtent ? computedExtent.clamp(minExtent, 108.0) : minExtent;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: AppCard(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    _MonthNavButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Tháng trước',
                      onTap: () => onChangeMonth(-1),
                    ),
                    Expanded(
                      child: Center(
                        child: InkWell(
                          onTap: onPickMonth == null
                              ? null
                              : () => _openMonthPicker(context),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xxs + 2,
                            ),
                            decoration: BoxDecoration(
                              color: isLight
                                  ? AppColors.lightSoftSurface
                                  : AppColors.darkSoftSurface,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                              border: Border.all(
                                color: isLight
                                    ? AppColors.lightCardBorder
                                    : AppColors.darkCardBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Tháng ${focusedMonth.month}/${focusedMonth.year}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                ),
                                if (onPickMonth != null) ...[
                                  const SizedBox(width: 2),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (!isCurrentMonth && onPickMonth != null) ...[
                      TextButton(
                        onPressed: () =>
                            onPickMonth!(DateTime(now.year, now.month)),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                          ),
                        ),
                        child: const Text('Hôm nay'),
                      ),
                      const SizedBox(width: 2),
                    ],
                    _MonthNavButton(
                      icon: Icons.chevron_right_rounded,
                      tooltip: 'Tháng sau',
                      onTap: () => onChangeMonth(1),
                    ),
                  ],
                ),
                const AppGap.sm(),
                const _WeekdayHeader(),
                Divider(
                  height: AppSpacing.sm,
                  color: isLight
                      ? AppColors.lightCardBorder
                      : AppColors.darkCardBorder,
                ),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    mainAxisExtent: cellExtent,
                  ),
                  itemCount: totalCells,
                  itemBuilder: (context, index) {
                    if (index < leadingEmpty) {
                      return const SizedBox.shrink();
                    }
                    final dayNum = index - leadingEmpty + 1;
                    final date = DateTime(
                      focusedMonth.year,
                      focusedMonth.month,
                      dayNum,
                    );
                    final dayEntries = monthEntries
                        .where((e) => e.occurredAt.day == dayNum)
                        .toList(growable: false);
                    final isSelected =
                        selectedDay != null &&
                        selectedDay!.year == date.year &&
                        selectedDay!.month == date.month &&
                        selectedDay!.day == date.day;
                    final isToday =
                        now.year == date.year &&
                        now.month == date.month &&
                        now.day == date.day;

                    return _CalendarDayCell(
                      dayNumber: dayNum,
                      dayEntries: dayEntries,
                      isSelected: isSelected,
                      isToday: isToday,
                      onTap: () {
                        if (isSelected) {
                          _openDayTransactionsSheet(context, date, dayEntries);
                        } else {
                          onSelectDay(date);
                        }
                      },
                    );
                  },
                ),
                const AppGap.xs(),
                InkWell(
                  onTap: selectedDay == null
                      ? null
                      : () => _openDayTransactionsSheet(
                          context,
                          selectedDay!,
                          selectedEntries,
                        ),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.xxs + 2,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.touch_app_rounded,
                          size: 14,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            selectedDay == null
                                ? 'Chọn 1 ngày, chạm lần nữa để xem danh sách giao dịch'
                                : 'Ngày ${selectedDay!.day}/${selectedDay!.month}: ${selectedEntries.length} GD · Chạm lại để mở danh sách',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        if (selectedDay != null)
                          Icon(
                            Icons.open_in_new_rounded,
                            size: 14,
                            color: scheme.primary,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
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
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isLight
                ? AppColors.lightSoftSurface
                : AppColors.darkSoftSurface,
            shape: BoxShape.circle,
            border: Border.all(
              color: isLight
                  ? AppColors.lightCardBorder
                  : AppColors.darkCardBorder,
            ),
          ),
          child: Icon(icon, size: 20),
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
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final scheme = Theme.of(context).colorScheme;
    final hasEntries = dayEntries.isNotEmpty;
    final firstPhotoPath = dayEntries
        .expand((e) => e.photoPaths)
        .cast<String?>()
        .firstWhere((_) => true, orElse: () => null);
    final hasPhoto = firstPhotoPath != null;
    final hasLocalPhoto =
        hasPhoto &&
        !kIsWeb &&
        !firstPhotoPath.startsWith('receipt_') &&
        File(firstPhotoPath).existsSync();
    final totalExpense = dayEntries
        .where((e) => e.type == CashEntryType.expense)
        .fold(0, (s, e) => s + e.amount);
    final totalIncome = dayEntries
        .where((e) => e.type == CashEntryType.income)
        .fold(0, (s, e) => s + e.amount);

    final bgColor = isSelected
        ? scheme.primary.withValues(alpha: isLight ? 0.1 : 0.2)
        : hasEntries
        ? (isLight ? AppColors.lightSoftSurface : AppColors.darkSoftSurface)
        : Colors.transparent;

    final borderColor = isSelected
        ? scheme.primary
        : hasEntries
        ? (isLight ? AppColors.lightCardBorder : AppColors.darkCardBorder)
        : Colors.transparent;

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Ngày $dayNumber, ${dayEntries.length} giao dịch',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: AnimatedContainer(
          duration: AppDurations.fast,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: borderColor,
              width: isSelected ? 1.5 : 1,
            ),
            boxShadow: isSelected ? AppShadows.subtle(isLight) : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md - 1),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasLocalPhoto) ...[
                  Image.file(
                    File(firstPhotoPath),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.38),
                          Colors.black.withValues(alpha: 0.62),
                        ],
                      ),
                    ),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 5, 4, 5),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: hasPhoto && !hasLocalPhoto
                              ? MainAxisAlignment.spaceBetween
                              : MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isToday
                                    ? scheme.primary
                                    : (isSelected
                                          ? scheme.primary
                                                .withValues(alpha: 0.18)
                                          : Colors.transparent),
                                shape: BoxShape.circle,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '$dayNumber',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        fontWeight:
                                            isToday || isSelected || hasEntries
                                            ? FontWeight.w800
                                            : FontWeight.w500,
                                        color: hasLocalPhoto
                                            ? Colors.white
                                            : isToday
                                            ? scheme.onPrimary
                                            : isSelected
                                            ? scheme.primary
                                            : hasEntries
                                            ? scheme.onSurface
                                            : scheme.onSurfaceVariant,
                                      ),
                                ),
                              ),
                            ),
                            if (hasPhoto && !hasLocalPhoto) ...[
                              const SizedBox(width: 2),
                              Icon(
                                Icons.photo_camera_rounded,
                                size: 11,
                                color: scheme.secondary,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (totalExpense > 0 || totalIncome > 0)
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (totalIncome > 0)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _compactVnd(totalIncome),
                                  maxLines: 1,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: hasLocalPhoto
                                            ? AppColors.incomeDark
                                            : AppColors.incomeFor(context),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ),
                            if (totalExpense > 0)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _compactVnd(-totalExpense),
                                  maxLines: 1,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: hasLocalPhoto
                                            ? Colors.white
                                            : AppColors.expenseFor(context),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ),
                          ],
                        )
                      else
                        const SizedBox(height: 2),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _compactVnd(int signedAmount) {
    final prefix = signedAmount >= 0 ? '+' : '-';
    final abs = signedAmount.abs();
    if (abs >= 1000000) {
      return '$prefix${(abs / 1000000).toStringAsFixed(1)}M';
    }
    if (abs >= 1000) {
      return '$prefix${(abs / 1000).round()}k';
    }
    return CurrencyFormatter.formatVnd(signedAmount);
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
    final isLight = Theme.of(context).brightness == Brightness.light;
    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => setState(() => _year--),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Text(
            'Năm $_year',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _year++),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
      content: SizedBox(
        width: 280,
        child: GridView.builder(
          shrinkWrap: true,
          itemCount: 12,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.1,
          ),
          itemBuilder: (context, idx) {
            final month = idx + 1;
            final isSelected =
                _year == widget.initialMonth.year &&
                month == widget.initialMonth.month;
            return InkWell(
              onTap: () => Navigator.of(context).pop(DateTime(_year, month)),
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? scheme.primary
                      : (isLight
                            ? AppColors.lightSoftSurface
                            : AppColors.darkSoftSurface),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: isSelected
                        ? scheme.primary
                        : (isLight
                              ? AppColors.lightCardBorder
                              : AppColors.darkCardBorder),
                  ),
                ),
                child: Text(
                  'Tháng $month',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: isSelected ? scheme.onPrimary : scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
