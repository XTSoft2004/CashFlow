import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/molecules/confirm_dialog.dart';
import 'package:cash_flow/ui/components/molecules/ledger_move_row.dart';
import 'package:cash_flow/ui/components/organisms/oc_reaction.dart';

Future<bool> confirmDeleteTransfer(
  BuildContext context,
  WalletTransfer transfer,
) => showConfirmDialog(
  context,
  title: 'Xoá lần chuyển này?',
  message:
      '${CurrencyFormatter.formatVnd(transfer.amount)} sẽ trở lại ví '
      '${transfer.fromWallet}.',
  confirmLabel: 'Xoá',
  cancelLabel: 'Huỷ',
);

String formatTransferTime(WalletTransfer transfer) {
  final d = transfer.occurredAt;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} · '
      '${two(d.hour)}:${two(d.minute)}';
}

/// Ledger row for a transfer; swipe to delete.
class TransferListItem extends StatelessWidget {
  const TransferListItem({
    super.key,
    required this.transfer,
    required this.onTap,
    required this.onDelete,
    this.showBottomDivider = true,
  });

  final WalletTransfer transfer;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final bool showBottomDivider;

  @override
  Widget build(BuildContext context) {
    final danger = AppColors.expenseFor(context);
    return Dismissible(
      key: ValueKey('dismiss-${transfer.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDeleteTransfer(context, transfer),
      onDismissed: (_) {
        OcReaction.show(
          context,
          OcMotion.delete,
          message: 'Đã xoá lần chuyển',
        );
        onDelete();
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.md),
        color: danger.withValues(alpha: 0.12),
        child: Icon(LucideIcons.trash2, size: 18, color: danger),
      ),
      child: LedgerMoveRow(
        icon: LucideIcons.arrowLeftRight,
        title: '${transfer.fromWallet} → ${transfer.toWallet}',
        subtitle: ['Chuyển khoản', ?transfer.note].join(' · '),
        amount: transfer.amount,
        time: transfer.occurredAt,
        showBottomDivider: showBottomDivider,
        onTap: onTap,
      ),
    );
  }
}
