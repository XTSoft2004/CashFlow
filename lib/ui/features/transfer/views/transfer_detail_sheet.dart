import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/transfer/views/widgets/transfer_list_item.dart';

Future<void> showTransferDetail(
  BuildContext context, {
  required WalletTransfer transfer,
  required VoidCallback onDelete,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: false,
  builder: (_) => _TransferDetailSheet(transfer: transfer, onDelete: onDelete),
);

class _TransferDetailSheet extends StatelessWidget {
  const _TransferDetailSheet({required this.transfer, required this.onDelete});

  final WalletTransfer transfer;
  final VoidCallback onDelete;

  Future<void> _delete(BuildContext context) async {
    if (!await confirmDeleteTransfer(context, transfer)) return;
    if (!context.mounted) return;
    Navigator.of(context).pop();
    onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final danger = AppColors.expenseFor(context);
    final note = transfer.note;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CashFlowSheetHeader(title: 'Chi tiết chuyển khoản'),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: OcMotionPlayer(OcMotion.swapShell, size: 132),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      CurrencyFormatter.formatVnd(transfer.amount),
                      style: textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Text(
                    'Không tính vào thu chi',
                    textAlign: TextAlign.center,
                    style: textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const AppGap.md(),
                  AppCard(
                    child: Column(
                      children: [
                        _DetailRow('Từ ví', transfer.fromWallet),
                        const Divider(height: AppSpacing.lg),
                        _DetailRow('Sang ví', transfer.toWallet),
                        const Divider(height: AppSpacing.lg),
                        _DetailRow('Thời gian', formatTransferTime(transfer)),
                        if (note != null) ...[
                          const Divider(height: AppSpacing.lg),
                          _DetailRow('Ghi chú', note),
                        ],
                      ],
                    ),
                  ),
                  const AppGap.md(),
                  OutlinedButton.icon(
                    onPressed: () => _delete(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: danger,
                      side: BorderSide(color: danger, width: AppStroke.carved),
                      minimumSize: const Size(0, 48),
                    ),
                    icon: const Icon(LucideIcons.trash2, size: 16),
                    label: const Text('Xoá'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const AppGap.md(),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}
