import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/confirm_dialog.dart';

/// Clean 2-line fintech transaction row with category icon tile, flush-right
/// amount & date column, and swipe-to-delete support.
class CashEntryListItem extends StatelessWidget {
  const CashEntryListItem({
    super.key,
    required this.entry,
    this.isAmountHidden = false,
    this.onTap,
    this.onDelete,
  });

  final CashEntry entry;
  final bool isAmountHidden;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  String _formatShortDate(DateTime date) {
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return 'Hôm nay';
    }
    return '${date.day}/${date.month}';
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = entry.type == CashEntryType.income;
    final amountColor =
        isIncome ? AppColors.incomeFor(context) : AppColors.expenseFor(context);
    final prefix = isIncome ? '+' : '-';
    final catColor = AppColors.categoryColor(entry.category);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final card = AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.sm,
      ),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: catColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              AppColors.categoryIcon(entry.category),
              color: catColor,
              size: 21,
            ),
          ),
          const AppGap.sm(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const AppGap.xxs(),
                Row(
                  children: [
                    Flexible(
                      child: AppBadge(
                        label: AppColors.categoryLabel(entry.category),
                        color: catColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        entry.walletName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const AppGap.sm(),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.44,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isAmountHidden
                        ? '•••• ₫'
                        : '$prefix${CurrencyFormatter.formatVnd(entry.amount)}',
                    maxLines: 1,
                    style: textTheme.titleSmall?.copyWith(
                      color: amountColor,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const AppGap.xxs(),
                  Text(
                    _formatShortDate(entry.occurredAt),
                    maxLines: 1,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (onDelete == null) {
      return card;
    }

    return Dismissible(
      key: ValueKey('dismiss-${entry.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => showConfirmDialog(
        context,
        title: 'Xóa giao dịch?',
        message: 'Bạn có chắc muốn xóa giao dịch "${entry.title}" không?',
      ),
      onDismissed: (_) => onDelete!(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.expenseFor(context).withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: AppColors.expenseFor(context),
        ),
      ),
      child: card,
    );
  }
}
