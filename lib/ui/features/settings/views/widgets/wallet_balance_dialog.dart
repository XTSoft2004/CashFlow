import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_dialog.dart';

/// Asks for the real balance of [walletName]. Null when the user backs out.
Future<int?> showWalletBalanceDialog(
  BuildContext context, {
  required String walletName,
  required int balance,
}) => showDialog<int>(
  context: context,
  builder: (_) => _WalletBalanceDialog(
    walletName: walletName,
    balance: balance,
  ),
);

class _WalletBalanceDialog extends StatefulWidget {
  const _WalletBalanceDialog({required this.walletName, required this.balance});

  final String walletName;
  final int balance;

  @override
  State<_WalletBalanceDialog> createState() => _WalletBalanceDialogState();
}

class _WalletBalanceDialogState extends State<_WalletBalanceDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    final text = CurrencyFormatter.formatThousands(
      widget.balance,
      separator: '.',
    );
    // Selected, so typing replaces the old figure.
    _controller = TextEditingController.fromValue(
      TextEditingValue(
        text: text,
        selection: TextSelection(baseOffset: 0, extentOffset: text.length),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final amount = CurrencyFormatter.parseVnd(_controller.text);
    if (amount == null) {
      setState(() => _error = 'Vui lòng nhập số dư.');
      return;
    }
    Navigator.of(context).pop(
      _controller.text.startsWith('-') ? -amount : amount,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppDialog(
      title: 'Chỉnh số dư',
      subtitle: widget.walletName,
      icon: LucideIcons.pencil,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            textInputAction: TextInputAction.done,
            inputFormatters: [
              LengthLimitingTextInputFormatter(20),
              const VndThousandsInputFormatter(
                separator: '.',
                allowNegative: true,
              ),
            ],
            style: theme.textTheme.titleLarge,
            decoration: InputDecoration(
              labelText: 'Số tiền thực có trong ví',
              suffixText: '₫',
              errorText: _error,
            ),
            onSubmitted: (_) => _save(),
          ),
          const AppGap.xs(),
          Text(
            'Chỉ đổi số dư ví, không tính vào thu chi.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: [
        AppDialogAction(
          label: 'Huỷ',
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppDialogAction(label: 'Lưu', isPrimary: true, onPressed: _save),
      ],
    );
  }
}
