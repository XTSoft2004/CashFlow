import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';

Future<WalletItem?> showWalletPicker(
  BuildContext context, {
  required String title,
  required List<WalletItem> wallets,
  required Map<String, int> balances,
  WalletItem? selected,
}) => showModalBottomSheet<WalletItem>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: false,
  builder: (sheetContext) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CashFlowSheetHeader(title: title),
        Flexible(
          child: SafeArea(
            top: false,
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: wallets.length,
              separatorBuilder: (_, _) => const AppGap.xs(),
              itemBuilder: (_, i) => _WalletRow(
                wallet: wallets[i],
                balance: balances[wallets[i].name] ?? 0,
                selected: wallets[i].name == selected?.name,
                onTap: () => Navigator.of(sheetContext).pop(wallets[i]),
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);

class _WalletRow extends StatelessWidget {
  const _WalletRow({
    required this.wallet,
    required this.balance,
    required this.selected,
    required this.onTap,
  });

  final WalletItem wallet;
  final int balance;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      backgroundColor: selected ? AppColors.goldSoft : null,
      borderColor: selected ? null : AppColors.borderFor(context),
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Center(
              child: WalletAvatar(
                walletName: wallet.name,
                iconKey: wallet.iconKey,
                color: Color(wallet.colorValue),
                size: 32,
              ),
            ),
          ),
          const AppGap.sm(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wallet.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall,
                ),
                Text(
                  CurrencyFormatter.formatVnd(balance),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    color: balance < 0
                        ? AppColors.expenseFor(context)
                        : AppColors.incomeFor(context),
                  ),
                ),
              ],
            ),
          ),
          if (selected)
            const Icon(LucideIcons.check, size: 20, color: AppColors.ink),
        ],
      ),
    );
  }
}
