import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/features/debt/view_models/debt_view_model.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_labels.dart';

/// Home-screen line about unpaid loans; takes no room when there are none.
class DebtSummaryCard extends StatelessWidget {
  const DebtSummaryCard({
    super.key,
    required this.viewModel,
    required this.isAmountHidden,
    required this.onTap,
  });

  final DebtViewModel viewModel;
  final bool isAmountHidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final state = viewModel.state;
        if (state.open.isEmpty) return const SizedBox.shrink();
        final now = DateTime.now();
        final next = state.open.first;
        final isPressing = (next.daysLeft(now) ?? 99) <= 3;
        final textTheme = Theme.of(context).textTheme;
        String money(int amount) =>
            isAmountHidden ? '•••• ₫' : CurrencyFormatter.formatVnd(amount);
        final lent = state.outstanding(DebtDirection.lent);
        final owed = state.outstanding(DebtDirection.borrowed);
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            0,
          ),
          child: AppCard(
            onTap: onTap,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                Icon(
                  isPressing ? LucideIcons.bellRing : LucideIcons.handCoins,
                  size: 22,
                  color: isPressing
                      ? next.dueColor(context, now)
                      : AppColors.ink,
                ),
                const AppGap.sm(),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isPressing
                            ? '${next.headline} · ${next.dueLabel(now)}'
                            : 'Sổ vay nợ',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        [
                          if (lent > 0) 'Được trả ${money(lent)}',
                          if (owed > 0) 'Phải trả ${money(owed)}',
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(LucideIcons.chevronRight, size: 18),
              ],
            ),
          ),
        );
      },
    );
  }
}
