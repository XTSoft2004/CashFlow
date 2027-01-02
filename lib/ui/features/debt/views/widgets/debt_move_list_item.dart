import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/ui/components/molecules/ledger_move_row.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_labels.dart';

/// Ledger row for a loan or a repayment. Not swipeable: removing a loan takes
/// its repayments along, so that is done from the detail sheet.
class DebtMoveListItem extends StatelessWidget {
  const DebtMoveListItem({
    super.key,
    required this.move,
    required this.onTap,
    this.showBottomDivider = true,
  });

  final DebtMove move;
  final VoidCallback onTap;
  final bool showBottomDivider;

  @override
  Widget build(BuildContext context) {
    final at = move.occurredAt;
    return LedgerMoveRow(
      icon: LucideIcons.handCoins,
      title: move.title,
      subtitle: [
        'Vay nợ',
        move.walletName ?? 'Không đổi số dư',
        ?move.debt.note,
      ].join(' · '),
      amount: move.amount,
      // A day picked from the calendar carries no time.
      time: at.hour == 0 && at.minute == 0 && at.second == 0 ? null : at,
      showBottomDivider: showBottomDivider,
      onTap: onTap,
    );
  }
}
