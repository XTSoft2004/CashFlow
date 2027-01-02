import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/app_progress_bar.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/confirm_dialog.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/components/organisms/oc_reaction.dart';
import 'package:cash_flow/ui/components/organisms/section_header.dart';
import 'package:cash_flow/ui/features/debt/view_models/debt_view_model.dart';
import 'package:cash_flow/ui/features/debt/views/debt_form_sheet.dart';
import 'package:cash_flow/ui/features/debt/views/debt_payment_sheet.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_labels.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';

Future<void> showDebtDetail(
  BuildContext context, {
  required String debtId,
  required DebtViewModel viewModel,
  required SettingsViewModel settingsViewModel,
  required CategoryTagRepository categoryTagRepository,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: false,
  builder: (_) => _DebtDetailSheet(
    debtId: debtId,
    viewModel: viewModel,
    settingsViewModel: settingsViewModel,
    categoryTagRepository: categoryTagRepository,
  ),
);

class _DebtDetailSheet extends StatelessWidget {
  const _DebtDetailSheet({
    required this.debtId,
    required this.viewModel,
    required this.settingsViewModel,
    required this.categoryTagRepository,
  });

  final String debtId;
  final DebtViewModel viewModel;
  final SettingsViewModel settingsViewModel;
  final CategoryTagRepository categoryTagRepository;

  Future<void> _pay(BuildContext context, Debt debt) async {
    final payment = await showDebtPaymentSheet(
      context,
      debt: debt,
      viewModel: viewModel,
      settingsViewModel: settingsViewModel,
      categoryTagRepository: categoryTagRepository,
    );
    if (payment == null || !context.mounted) return;
    final done = payment.amount == debt.remaining;
    OcReaction.show(
      context,
      done ? OcMotion.celebrate : OcMotion.save,
      message: done
          ? 'Xong nợ với ${debt.person} rồi!'
          : 'Đã ghi ${CurrencyFormatter.formatVnd(payment.amount)}',
    );
  }

  void _edit(BuildContext context, Debt debt) => showDebtForm(
    context,
    viewModel: viewModel,
    settingsViewModel: settingsViewModel,
    categoryTagRepository: categoryTagRepository,
    initial: debt,
  );

  Future<void> _delete(BuildContext context, Debt debt) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Xoá khoản vay này?',
      message:
          'Các lần trả cũng bị xoá, số dư ví trở lại như chưa có khoản này. '
          'Nếu nợ đã trả xong, bạn cứ để nguyên trong sổ.',
      confirmLabel: 'Xoá',
      cancelLabel: 'Huỷ',
    );
    if (!confirmed) return;
    final result = await viewModel.deleteDebt(debt.id);
    if (!context.mounted) return;
    if (!result.isOk) return _showFailure(context);
    Navigator.of(context).pop();
    OcReaction.show(context, OcMotion.delete, message: 'Đã xoá khoản vay');
  }

  Future<void> _deletePayment(BuildContext context, DebtPayment p) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Xoá lần trả này?',
      message:
          '${CurrencyFormatter.formatVnd(p.amount)} sẽ được tính lại là '
          'chưa trả.',
      confirmLabel: 'Xoá',
      cancelLabel: 'Huỷ',
    );
    if (!confirmed) return;
    final result = await viewModel.deletePayment(p.id);
    if (context.mounted && !result.isOk) _showFailure(context);
  }

  void _showFailure(BuildContext context) => OcReaction.show(
    context,
    OcMotion.crack,
    message: 'Chưa xoá được. Bạn thử lại nhé.',
  );

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final debt = viewModel.state.byId(debtId);
          // Deleted: the sheet is on its way out.
          if (debt == null) return const SizedBox.shrink();
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CashFlowSheetHeader(title: debt.headline),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    _Balance(debt: debt),
                    const AppGap.md(),
                    if (!debt.isSettled) ...[
                      FilledButton.icon(
                        onPressed: () => _pay(context, debt),
                        icon: const Icon(LucideIcons.handCoins, size: 18),
                        label: const Text('Ghi lần trả'),
                      ),
                      const AppGap.md(),
                    ],
                    _Facts(debt: debt),
                    if (debt.payments.isNotEmpty) ...[
                      const AppGap.md(),
                      SectionHeader(
                        title: 'Đã trả ${debt.payments.length} lần',
                      ),
                      const AppGap.xs(),
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        child: Column(
                          children: [
                            for (final (i, p) in debt.payments.indexed) ...[
                              if (i > 0) const Divider(height: 1),
                              _PaymentRow(
                                payment: p,
                                onDelete: () => _deletePayment(context, p),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const AppGap.md(),
                    _Actions(
                      onEdit: () => _edit(context, debt),
                      onDelete: () => _delete(context, debt),
                    ),
                    SizedBox(height: MediaQuery.paddingOf(context).bottom),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance({required this.debt});

  final Debt debt;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    return Column(
      children: [
        Text(
          debt.isSettled ? 'Đã trả đủ' : 'Còn lại',
          style: textTheme.labelMedium,
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            CurrencyFormatter.formatVnd(
              debt.isSettled ? debt.amount : debt.remaining,
            ),
            style: textTheme.headlineMedium?.copyWith(
              color: debt.isSettled
                  ? null
                  : debtColor(context, debt.direction),
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const AppGap.xs(),
        AppBadge(
          label: debt.dueLabel(now),
          color: debt.dueColor(context, now),
        ),
        if (debt.paid > 0 && !debt.isSettled) ...[
          const AppGap.sm(),
          AppProgressBar(
            value: debt.paid / debt.amount,
            color: AppColors.leaf,
          ),
        ],
      ],
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.debt});

  final Debt debt;

  @override
  Widget build(BuildContext context) {
    final due = debt.dueDate;
    final rows = [
      (
        debt.isLent ? 'Cho vay' : 'Đi vay',
        CurrencyFormatter.formatVnd(debt.amount),
      ),
      if (debt.paid > 0) ('Đã trả', CurrencyFormatter.formatVnd(debt.paid)),
      ('Ngày vay', formatDay(debt.startedAt)),
      if (due != null) ('Hẹn trả', formatDay(due)),
      ('Ví', debt.walletName ?? 'Không đổi số dư'),
      if (debt.note != null) ('Ghi chú', debt.note!),
    ];
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        children: [
          for (final (i, (label, value)) in rows.indexed) ...[
            if (i > 0) const AppGap.sm(),
            Row(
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
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment, required this.onDelete});

  final DebtPayment payment;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  CurrencyFormatter.formatVnd(payment.amount),
                  style: textTheme.titleSmall,
                ),
                Text(
                  [formatDay(payment.paidAt), ?payment.walletName].join(' · '),
                  style: textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          onPressed: onDelete,
          tooltip: 'Xoá lần trả',
          icon: const Icon(LucideIcons.trash2, size: 16),
        ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.onEdit, required this.onDelete});

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final danger = AppColors.expenseFor(context);
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onEdit,
            icon: const Icon(LucideIcons.pencil, size: 16),
            label: const Text('Sửa'),
          ),
        ),
        const AppGap.sm(),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onDelete,
            style: OutlinedButton.styleFrom(
              foregroundColor: danger,
              side: BorderSide(color: danger, width: AppStroke.carved),
            ),
            icon: const Icon(LucideIcons.trash2, size: 16),
            label: const Text('Xoá'),
          ),
        ),
      ],
    );
  }
}
