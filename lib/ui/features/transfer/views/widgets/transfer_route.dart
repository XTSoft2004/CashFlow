import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';

/// The two wallets of a transfer, source above destination, joined by a round
/// button that turns the direction. Previews both balances for [amount].
class TransferRoute extends StatelessWidget {
  const TransferRoute({
    super.key,
    required this.from,
    required this.to,
    required this.fromBalance,
    required this.toBalance,
    required this.amount,
    required this.onPickFrom,
    required this.onPickTo,
    required this.onSwap,
  });

  final WalletItem from;
  final WalletItem to;
  final int fromBalance;
  final int toBalance;
  final int amount;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Column(
          children: [
            _WalletPanel(
              label: 'Từ ví',
              wallet: from,
              balance: fromBalance,
              balanceAfter: fromBalance - amount,
              background: AppColors.cream,
              onTap: onPickFrom,
            ),
            const AppGap.md(),
            _WalletPanel(
              label: 'Sang ví',
              wallet: to,
              balance: toBalance,
              balanceAfter: toBalance + amount,
              onTap: onPickTo,
            ),
          ],
        ),
        _SwapButton(onPressed: onSwap),
      ],
    );
  }
}

class _WalletPanel extends StatelessWidget {
  const _WalletPanel({
    required this.label,
    required this.wallet,
    required this.balance,
    required this.balanceAfter,
    required this.onTap,
    this.background,
  });

  final String label;
  final WalletItem wallet;
  final int balance;
  final int balanceAfter;
  final VoidCallback onTap;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final changes = balanceAfter != balance;
    return AppCard(
      onTap: onTap,
      backgroundColor: background,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Center(
              child: WalletAvatar(
                walletName: wallet.name,
                iconKey: wallet.iconKey,
                color: Color(wallet.colorValue),
                size: 34,
              ),
            ),
          ),
          const AppGap.sm(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(color: muted),
                ),
                Text(
                  wallet.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const AppGap.xs(),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    changes ? 'Sau khi chuyển' : 'Số dư',
                    style: textTheme.labelSmall?.copyWith(color: muted),
                  ),
                  Text(
                    CurrencyFormatter.formatVnd(balanceAfter),
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: balanceAfter < 0
                          ? AppColors.expenseFor(context)
                          : AppColors.incomeFor(context),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const AppGap.xxs(),
          Icon(LucideIcons.chevronDown, size: 18, color: muted),
        ],
      ),
    );
  }
}

class _SwapButton extends StatefulWidget {
  const _SwapButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_SwapButton> createState() => _SwapButtonState();
}

class _SwapButtonState extends State<_SwapButton> {
  int _halfTurns = 0;

  @override
  Widget build(BuildContext context) {
    return AnimatedRotation(
      turns: _halfTurns / 2,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppDurations.normal,
      curve: Curves.easeOutBack,
      child: IconButton(
        tooltip: 'Đổi chiều chuyển',
        onPressed: () {
          setState(() => _halfTurns++);
          widget.onPressed();
        },
        style: IconButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.ink,
          fixedSize: const Size.square(40),
          minimumSize: const Size.square(40),
          tapTargetSize: MaterialTapTargetSize.padded,
          side: const BorderSide(color: AppColors.ink, width: AppStroke.bold),
          shape: const CircleBorder(),
        ),
        icon: const Icon(LucideIcons.arrowDown, size: 20),
      ),
    );
  }
}
