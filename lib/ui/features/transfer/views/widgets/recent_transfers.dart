import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/organisms/section_header.dart';
import 'package:cash_flow/ui/features/transfer/views/widgets/transfer_list_item.dart';

/// Past transfers, each removable in case it was entered by mistake.
class RecentTransfers extends StatefulWidget {
  const RecentTransfers({
    super.key,
    required this.transfers,
    required this.onDelete,
  });

  final List<WalletTransfer> transfers;
  final ValueChanged<WalletTransfer> onDelete;

  @override
  State<RecentTransfers> createState() => _RecentTransfersState();
}

class _RecentTransfersState extends State<RecentTransfers> {
  static const _preview = 3;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final all = widget.transfers;
    final shown = _expanded ? all : all.take(_preview).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Đã chuyển gần đây',
          trailing: all.length > _preview
              ? TextButton(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  child: Text(_expanded ? 'Thu gọn' : 'Xem tất cả'),
                )
              : null,
        ),
        const AppGap.xs(),
        AppCard(
          padding: const EdgeInsets.only(
            left: AppSpacing.sm,
            top: AppSpacing.xxs,
            bottom: AppSpacing.xxs,
          ),
          child: Column(
            children: [
              for (final (i, transfer) in shown.indexed) ...[
                if (i > 0) const Divider(),
                _TransferRow(
                  transfer: transfer,
                  onDelete: () => widget.onDelete(transfer),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _TransferRow extends StatelessWidget {
  const _TransferRow({required this.transfer, required this.onDelete});

  final WalletTransfer transfer;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final note = transfer.note;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${transfer.fromWallet} → ${transfer.toWallet}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelLarge,
              ),
              Text(
                [formatTransferTime(transfer), ?note].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(color: muted),
              ),
            ],
          ),
        ),
        const AppGap.xs(),
        Text(
          CurrencyFormatter.formatCompactVnd(transfer.amount),
          style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        IconButton(
          tooltip: 'Xoá lần chuyển',
          onPressed: onDelete,
          icon: Icon(
            LucideIcons.trash2,
            size: 16,
            color: AppColors.expenseFor(context),
          ),
        ),
      ],
    );
  }
}
