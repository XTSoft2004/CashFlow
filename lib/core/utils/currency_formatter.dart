import 'package:flutter/services.dart';

/// Formats integer minor/major currency amounts without external intl bloat
/// until multi-locale formatting is required.
/// shortcut: VND-style dot grouping only, upgrade to package:intl when multi-currency locales are added.
abstract final class CurrencyFormatter {
  static String formatThousands(int amount, {String separator = ','}) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final reverseIndex = digits.length - i;
      if (i > 0 && reverseIndex % 3 == 0) {
        buffer.write(separator);
      }
      buffer.write(digits[i]);
    }
    return '${isNegative ? '-' : ''}$buffer';
  }

  static String formatVnd(int amount) =>
      '${formatThousands(amount, separator: '.')} ₫';

  static String formatCompactVnd(int amount) {
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 1000000) {
      final m = abs / 1000000;
      final text = (abs % 1000000 == 0)
          ? m.toStringAsFixed(0)
          : m.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
      return '$sign${text}tr';
    }
    if (abs >= 1000) {
      final k = abs / 1000;
      final text = (abs % 1000 == 0)
          ? k.toStringAsFixed(0)
          : k.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
      return '$sign${text}k';
    }
    return '$sign$abs₫';
  }

  static int? parseVnd(String input) {
    final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return int.tryParse(digits);
  }
}

/// Live `TextInputFormatter` that formats digits as `1,000` / `100,000`.
class VndThousandsInputFormatter extends TextInputFormatter {
  const VndThousandsInputFormatter({this.separator = ','});

  final String separator;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue();
    }
    final parsed = int.tryParse(digits);
    if (parsed == null) {
      return oldValue;
    }
    final formatted = CurrencyFormatter.formatThousands(
      parsed,
      separator: separator,
    );
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
