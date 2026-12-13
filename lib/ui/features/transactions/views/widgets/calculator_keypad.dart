import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';

/// Custom in-app calculator keypad for entering and computing VND amounts
/// (`+`, `-`, `×`, `÷`, `=`, `000`) without opening the OS numeric keyboard.
class CalculatorKeypad extends StatefulWidget {
  const CalculatorKeypad({
    super.key,
    required this.expression,
    required this.onExpressionChanged,
    required this.onDone,
  });

  final String expression;
  final ValueChanged<String> onExpressionChanged;
  final VoidCallback onDone;

  @override
  State<CalculatorKeypad> createState() => _CalculatorKeypadState();
}

class _CalculatorKeypadState extends State<CalculatorKeypad> {
  static const _ops = {'+', '-', '×', '÷'};
  Timer? _repeatDelay;
  Timer? _repeatTimer;

  @override
  void dispose() {
    _stopRepeat();
    super.dispose();
  }

  void _stopRepeat() {
    _repeatDelay?.cancel();
    _repeatDelay = null;
    _repeatTimer?.cancel();
    _repeatTimer = null;
  }

  void _startRepeatBackspace() {
    _stopRepeat();
    _repeatDelay = Timer(const Duration(milliseconds: 280), () {
      _repeatTimer = Timer.periodic(const Duration(milliseconds: 60), (_) {
        if (!mounted || widget.expression.isEmpty) {
          _stopRepeat();
          return;
        }
        _backspace();
      });
    });
  }

  void _pressDigit(String d) {
    final raw = widget.expression.replaceAll('.', '').replaceAll(',', '');
    if (d == '000' && (raw.isEmpty || _ops.contains(raw.characters.last))) {
      return;
    }
    widget.onExpressionChanged(CurrencyFormatter.formatExpression('$raw$d'));
  }

  void _pressOp(String op) {
    final raw = widget.expression.replaceAll('.', '').replaceAll(',', '');
    if (raw.isEmpty) return;
    final last = raw.characters.last;
    final next = _ops.contains(last)
        ? '${raw.substring(0, raw.length - 1)}$op'
        : '$raw$op';
    widget.onExpressionChanged(CurrencyFormatter.formatExpression(next));
  }

  void _backspace() {
    final raw = widget.expression.replaceAll('.', '').replaceAll(',', '');
    if (raw.isEmpty) return;
    widget.onExpressionChanged(
      CurrencyFormatter.formatExpression(raw.substring(0, raw.length - 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final surface = isLight
        ? AppColors.lightSoftSurface
        : AppColors.darkSoftSurface;
    final opBg = scheme.primary.withValues(alpha: 0.12);

    Widget keyBtn(
      String label, {
      VoidCallback? onTap,
      Color? bg,
      Color? fg,
      IconData? icon,
    }) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Material(
            color: bg ?? surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: onTap,
              child: Container(
                height: 44,
                alignment: Alignment.center,
                child: icon != null
                    ? Icon(icon, size: 19, color: fg ?? scheme.onSurface)
                    : Text(
                        label,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: fg ?? scheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ),
        ),
      );
    }

    Widget backspaceBtn() {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: GestureDetector(
            onTapDown: (_) => _startRepeatBackspace(),
            onTapUp: (_) => _stopRepeat(),
            onTapCancel: _stopRepeat,
            child: Material(
              color: surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: _backspace,
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.backspace_outlined,
                    size: 19,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: AppColors.borderFor(context))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              keyBtn(
                'C',
                onTap: () => widget.onExpressionChanged(''),
                fg: AppColors.expenseFor(context),
              ),
              keyBtn('÷', onTap: () => _pressOp('÷'), bg: opBg, fg: scheme.primary),
              keyBtn('×', onTap: () => _pressOp('×'), bg: opBg, fg: scheme.primary),
              backspaceBtn(),
            ],
          ),
          Row(
            children: [
              keyBtn('7', onTap: () => _pressDigit('7')),
              keyBtn('8', onTap: () => _pressDigit('8')),
              keyBtn('9', onTap: () => _pressDigit('9')),
              keyBtn('-', onTap: () => _pressOp('-'), bg: opBg, fg: scheme.primary),
            ],
          ),
          Row(
            children: [
              keyBtn('4', onTap: () => _pressDigit('4')),
              keyBtn('5', onTap: () => _pressDigit('5')),
              keyBtn('6', onTap: () => _pressDigit('6')),
              keyBtn('+', onTap: () => _pressOp('+'), bg: opBg, fg: scheme.primary),
            ],
          ),
          Row(
            children: [
              keyBtn('1', onTap: () => _pressDigit('1')),
              keyBtn('2', onTap: () => _pressDigit('2')),
              keyBtn('3', onTap: () => _pressDigit('3')),
              keyBtn(
                '=',
                onTap: widget.onDone,
                bg: scheme.primary.withValues(alpha: 0.18),
                fg: scheme.primary,
              ),
            ],
          ),
          Row(
            children: [
              keyBtn('0', onTap: () => _pressDigit('0')),
              keyBtn('000', onTap: () => _pressDigit('000')),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: FilledButton.icon(
                    onPressed: widget.onDone,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Xong'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
