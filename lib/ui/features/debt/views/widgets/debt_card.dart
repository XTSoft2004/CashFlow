import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/app_progress_bar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_labels.dart';

class DebtCard extends StatelessWidget {
  const DebtCard({super.key, required this.debt, required this.onTap});

  final Debt debt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final now = DateTime.now();
    final settled = debt.isSettled;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.sm),
      borderColor: settled ? AppColors.borderFor(context) : null,
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: settled
                    ? AppColors.softSurfaceFor(context)
                    : AppColors.goldSoft,
                child: Text(
                  debt.person.characters.first.toUpperCase(),
                  textScaler: TextScaler.noScaling,
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const AppGap.sm(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      debt.person,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const AppGap.xxs(),
                    AppBadge(
                      label: debt.dueLabel(now),
                      color: debt.dueColor(context, now),
                    ),
                  ],
                ),
              ),
              const AppGap.sm(),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    CurrencyFormatter.formatVnd(
                      settled ? debt.amount : debt.remaining,
                    ),
                    style: textTheme.titleMedium?.copyWith(
                      color: settled
                          ? muted
                          : debtColor(context, debt.direction),
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (debt.paid > 0 && !settled) ...[
            const AppGap.sm(),
            AppProgressBar(
              value: debt.paid / debt.amount,
              color: AppColors.leaf,
            ),
            const AppGap.xxs(),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Đã trả ${CurrencyFormatter.formatVnd(debt.paid)} / '
                '${CurrencyFormatter.formatVnd(debt.amount)}',
                style: textTheme.labelSmall?.copyWith(color: muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
