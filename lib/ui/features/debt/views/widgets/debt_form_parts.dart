import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/app_switch.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_labels.dart';
import 'package:cash_flow/ui/features/transfer/views/widgets/wallet_picker_sheet.dart';

/// Bottom-sheet form: header, scrolling fields and a save button that stays in
/// reach above the keyboard.
class DebtSheetFrame extends StatelessWidget {
  const DebtSheetFrame({
    super.key,
    required this.title,
    required this.children,
    required this.saveLabel,
    required this.onSave,
    this.subtitle,
    this.error,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final String saveLabel;
  final VoidCallback? onSave;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final danger = AppColors.expenseFor(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CashFlowSheetHeader(title: title, subtitle: subtitle),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(AppSpacing.md),
                children: children,
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.borderFor(context)),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (error != null) ...[
                      Text(
                        error!,
                        style: Theme.of(
                          context,
                        ).textTheme.labelMedium?.copyWith(color: danger),
                      ),
                      const AppGap.xs(),
                    ],
                    FilledButton(
                      onPressed: onSave,
                      child: Text(
                        saveLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Large centred amount with one-tap values under it.
class DebtAmountCard extends StatelessWidget {
  const DebtAmountCard({
    super.key,
    required this.controller,
    required this.label,
    required this.quickAmounts,
  });

  final TextEditingController controller;
  final String label;
  final List<({String label, int amount})> quickAmounts;

  static void setAmount(TextEditingController controller, int amount) {
    final text = CurrencyFormatter.formatThousands(amount, separator: '.');
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        children: [
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              LengthLimitingTextInputFormatter(18),
              const VndThousandsInputFormatter(separator: '.'),
            ],
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              labelText: label,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              floatingLabelAlignment: FloatingLabelAlignment.center,
              hintText: '0 ₫',
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              for (final quick in quickAmounts)
                ActionChip(
                  label: Text(quick.label),
                  onPressed: () => setAmount(controller, quick.amount),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A tappable row holding a day, with an optional way to clear it.
class DebtDateRow extends StatelessWidget {
  const DebtDateRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    this.onClear,
    this.emptyLabel = '',
  });

  final IconData icon;
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;
  final VoidCallback? onClear;
  final String emptyLabel;

  Future<void> _pick(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final start = value ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: start.isBefore(firstDate)
          ? firstDate
          : start.isAfter(lastDate)
          ? lastDate
          : start,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: label,
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final day = value;
    return InkWell(
      onTap: () => _pick(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Icon(icon, size: 18, color: muted),
            const AppGap.sm(),
            Expanded(child: Text(label, style: textTheme.bodyMedium)),
            const AppGap.xs(),
            Expanded(
              child: Text(
                day == null ? emptyLabel : formatDay(day),
                textAlign: TextAlign.end,
                style: textTheme.titleSmall?.copyWith(
                  color: day == null ? muted : null,
                ),
              ),
            ),
            if (day != null && onClear != null)
              IconButton(
                onPressed: onClear,
                tooltip: 'Bỏ ngày',
                icon: const Icon(LucideIcons.x, size: 16),
              )
            else
              const Padding(
                padding: EdgeInsets.only(left: AppSpacing.xxs),
                child: Icon(LucideIcons.chevronRight, size: 16),
              ),
          ],
        ),
      ),
    );
  }
}

/// Whether the money moved through a wallet, and which one.
class DebtWalletCard extends StatelessWidget {
  const DebtWalletCard({
    super.key,
    required this.label,
    required this.wallets,
    required this.balances,
    required this.selected,
    required this.enabled,
    required this.onEnabled,
    required this.onSelected,
  });

  final String label;
  final List<WalletItem> wallets;
  final Map<String, int> balances;
  final String selected;
  final bool enabled;
  final ValueChanged<bool> onEnabled;
  final ValueChanged<String> onSelected;

  Future<void> _pick(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final picked = await showWalletPicker(
      context,
      title: 'Chọn ví',
      wallets: wallets,
      balances: balances,
      selected: wallets.where((w) => w.name == selected).firstOrNull,
    );
    if (picked != null) onSelected(picked.name);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final wallet = wallets.where((w) => w.name == selected).firstOrNull;
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        children: [
          MergeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: textTheme.titleSmall),
                      if (!enabled)
                        Text(
                          'Số dư ví giữ nguyên, hợp với khoản cũ',
                          style: textTheme.labelSmall?.copyWith(color: muted),
                        ),
                    ],
                  ),
                ),
                AppSwitch(value: enabled, onChanged: onEnabled),
              ],
            ),
          ),
          if (enabled) ...[
            const Divider(height: AppSpacing.sm),
            InkWell(
              onTap: () => _pick(context),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    SizedBox(
                      width: 48,
                      child: Center(
                        child: WalletAvatar(
                          walletName: selected,
                          iconKey: wallet?.iconKey,
                          color: wallet == null
                              ? null
                              : Color(wallet.colorValue),
                          size: 28,
                        ),
                      ),
                    ),
                    const AppGap.sm(),
                    Expanded(
                      child: Text(
                        selected,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall,
                      ),
                    ),
                    const AppGap.xs(),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          CurrencyFormatter.formatVnd(balances[selected] ?? 0),
                          style: textTheme.labelMedium?.copyWith(color: muted),
                        ),
                      ),
                    ),
                    const AppGap.xxs(),
                    const Icon(LucideIcons.chevronRight, size: 16),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The wallet to start from: [preferred] while it exists, else the first one.
String initialWalletName(List<WalletItem> wallets, String? preferred) =>
    wallets.any((w) => w.name == preferred) || wallets.isEmpty
    ? preferred ?? 'Tiền mặt'
    : wallets.first.name;
