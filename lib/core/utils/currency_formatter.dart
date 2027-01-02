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

  /// Formats every numeric operand inside a calculator expression with `.`
  /// thousands separators (e.g. `100000+50000` -> `100.000+50.000`).
  static String formatExpression(String input) {
    final raw = input.replaceAll(',', '').replaceAll('.', '').replaceAll(' ', '');
    if (raw.isEmpty) return '';
    return raw.replaceAllMapped(RegExp(r'\d+'), (m) {
      final value = int.tryParse(m.group(0)!);
      if (value == null) return m.group(0)!;
      return formatThousands(value, separator: '.');
    });
  }

  /// Evaluates a simple arithmetic expression (`+`, `-`, `×`, `*`, `÷`, `/`)
  /// from the in-app calculator keypad and returns the rounded integer result.
  static int? evaluateExpression(String input) {
    final cleaned = input
        .replaceAll(',', '')
        .replaceAll('.', '')
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll(' ', '');
    if (cleaned.isEmpty) return null;
    if (RegExp(r'^[0-9]+$').hasMatch(cleaned)) {
      return int.tryParse(cleaned);
    }

    final tokens = <String>[];
    final buf = StringBuffer();
    for (var i = 0; i < cleaned.length; i++) {
      final ch = cleaned[i];
      if ('0123456789'.contains(ch)) {
        buf.write(ch);
      } else if ('+-*/'.contains(ch)) {
        if (buf.isEmpty) return null;
        tokens.add(buf.toString());
        buf.clear();
        tokens.add(ch);
      } else {
        return null;
      }
    }
    if (buf.isNotEmpty) {
      tokens.add(buf.toString());
    } else if (tokens.length >= 2) {
      // Trailing operator like "45000+" -> evaluate up to last number.
      tokens.removeLast();
    }
    if (tokens.isEmpty) return null;

    final values = <double>[double.parse(tokens.first)];
    final ops = <String>[];
    for (var i = 1; i + 1 < tokens.length; i += 2) {
      final op = tokens[i];
      final rhs = double.parse(tokens[i + 1]);
      if (op == '*' || op == '/') {
        if (op == '/' && rhs == 0) return null;
        final lhs = values.removeLast();
        values.add(op == '*' ? lhs * rhs : lhs / rhs);
      } else {
        ops.add(op);
        values.add(rhs);
      }
    }
    var result = values.first;
    for (var i = 0; i < ops.length; i++) {
      result = ops[i] == '+' ? result + values[i + 1] : result - values[i + 1];
    }
    if (!result.isFinite) return null;
    return result.round();
  }
}

/// Live `TextInputFormatter` that formats digits as `1,000` / `100,000`.
class VndThousandsInputFormatter extends TextInputFormatter {
  const VndThousandsInputFormatter({
    this.separator = ',',
    this.allowNegative = false,
  });

  final String separator;

  /// Keeps a leading minus, for balances that can be below zero.
  final bool allowNegative;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final sign = allowNegative && newValue.text.startsWith('-') ? '-' : '';
    if (digits.isEmpty) {
      return TextEditingValue(
        text: sign,
        selection: TextSelection.collapsed(offset: sign.length),
      );
    }
    final parsed = int.tryParse(digits);
    if (parsed == null) {
      return oldValue;
    }
    final formatted =
        sign +
        CurrencyFormatter.formatThousands(parsed, separator: separator);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
