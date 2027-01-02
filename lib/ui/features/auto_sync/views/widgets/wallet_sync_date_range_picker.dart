import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/data/services/imap_email_sync_service.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';

/// Per-wallet date range selector (`from xx` to `to yy`) for Gmail sync.
/// Passing `null` means incremental automatic sync from the last cursor.
class WalletSyncDateRangePicker extends StatelessWidget {
  const WalletSyncDateRangePicker({
    super.key,
    required this.walletName,
    required this.selectedRange,
    required this.onChanged,
    this.isBusy = false,
  });

  final String walletName;
  final SyncDateRange? selectedRange;
  final ValueChanged<SyncDateRange?> onChanged;
  final bool isBusy;

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  bool _sameRange(SyncDateRange? a, SyncDateRange b) {
    if (a == null) return false;
    final na = a.normalized();
    final nb = b.normalized();
    return na.from == nb.from && na.to == nb.to;
  }

  Future<void> _pickCustomRange(BuildContext context) async {
    final now = _dateOnly(DateTime.now());
    final initial = selectedRange?.normalized();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: initial?.from ?? now.subtract(const Duration(days: 6)),
        end: initial?.to ?? now,
      ),
      helpText: 'Chọn ngày đồng bộ cho ví $walletName',
      cancelText: 'Hủy',
      confirmText: 'Áp dụng',
      saveText: 'Áp dụng',
      fieldStartHintText: 'Từ ngày (xx)',
      fieldEndHintText: 'Đến ngày (yy)',
      fieldStartLabelText: 'Từ ngày',
      fieldEndLabelText: 'Đến ngày',
    );
    if (picked == null) return;
    onChanged(SyncDateRange(from: picked.start, to: picked.end));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final today = _dateOnly(DateTime.now());
    final todayRange = SyncDateRange(from: today, to: today);
    final sevenDaysRange = SyncDateRange(
      from: today.subtract(const Duration(days: 6)),
      to: today,
    );
    final thirtyDaysRange = SyncDateRange(
      from: today.subtract(const Duration(days: 29)),
      to: today,
    );
    final thisMonthRange = SyncDateRange(
      from: DateTime(today.year, today.month),
      to: today,
    );

    final activeRange = selectedRange?.normalized();
    final isPresetMatched = activeRange == null ||
        _sameRange(activeRange, todayRange) ||
        _sameRange(activeRange, sevenDaysRange) ||
        _sameRange(activeRange, thirtyDaysRange) ||
        _sameRange(activeRange, thisMonthRange);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: activeRange != null
              ? scheme.primary.withValues(alpha: 0.45)
              : scheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.calendarRange,
                size: 15,
                color: activeRange != null
                    ? scheme.primary
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  activeRange != null
                      ? 'Khoảng ngày của $walletName: ${activeRange.formatFull()}'
                      : 'Khoảng ngày của $walletName: Tự động (thư mới)',
                  style: textTheme.labelMedium?.copyWith(
                    color: activeRange != null
                        ? scheme.primary
                        : scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (activeRange != null)
                InkWell(
                  onTap: isBusy ? null : () => onChanged(null),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxs,
                      vertical: 2,
                    ),
                    child: Text(
                      'Mặc định',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const AppGap.xs(),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              _DatePresetChip(
                label: 'Tự động',
                selected: activeRange == null,
                onTap: isBusy ? null : () => onChanged(null),
              ),
              _DatePresetChip(
                label: 'Hôm nay',
                selected: _sameRange(activeRange, todayRange),
                onTap: isBusy ? null : () => onChanged(todayRange),
              ),
              _DatePresetChip(
                label: '7 ngày',
                selected: _sameRange(activeRange, sevenDaysRange),
                onTap: isBusy ? null : () => onChanged(sevenDaysRange),
              ),
              _DatePresetChip(
                label: '30 ngày',
                selected: _sameRange(activeRange, thirtyDaysRange),
                onTap: isBusy ? null : () => onChanged(thirtyDaysRange),
              ),
              _DatePresetChip(
                label: 'Tháng này',
                selected: _sameRange(activeRange, thisMonthRange),
                onTap: isBusy ? null : () => onChanged(thisMonthRange),
              ),
              _DatePresetChip(
                label: !isPresetMatched
                    ? activeRange.formatShort()
                    : 'Chọn xx – yy',
                icon: LucideIcons.calendarDays,
                selected: !isPresetMatched,
                onTap: isBusy ? null : () => _pickCustomRange(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DatePresetChip extends StatelessWidget {
  const _DatePresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: selected
          ? scheme.primaryContainer
          : scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs + 2,
            vertical: AppSpacing.xxs + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: selected
                  ? scheme.primary
                  : scheme.outlineVariant.withValues(alpha: 0.55),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 13,
                  color: selected
                      ? scheme.onPrimaryContainer
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xxs),
              ],
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: selected
                      ? scheme.onPrimaryContainer
                      : scheme.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
