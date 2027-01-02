import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';

/// How Ốc feels about this month's spending against the budget.
enum BudgetMood {
  none(OcPose.moodNone),
  safe(OcPose.moodSafe),
  warning(OcPose.moodWarning),
  exceeded(OcPose.moodExceeded);

  const BudgetMood(this.pose);

  /// Spending ratio from which the hero warns before the limit is reached.
  static const warningRatio = 0.85;

  factory BudgetMood.of({required int spent, required int budget}) {
    if (budget <= 0) return none;
    final ratio = spent / budget;
    if (ratio > 1) return exceeded;
    return ratio >= warningRatio ? warning : safe;
  }

  final OcPose pose;
}

/// Ốc standing beside the balance. Covers its eyes when amounts are hidden,
/// cracks its shell when the budget breaks, and otherwise blinks now and then.
class DashboardMascot extends StatefulWidget {
  const DashboardMascot({
    super.key,
    required this.mood,
    required this.amountsHidden,
    this.size = 148,
  });

  final BudgetMood mood;
  final bool amountsHidden;
  final double size;

  @override
  State<DashboardMascot> createState() => _DashboardMascotState();
}

class _DashboardMascotState extends State<DashboardMascot> {
  final _random = math.Random();
  Timer? _idleTimer;
  ({OcMotion motion, bool reversed})? _playing;

  @override
  void initState() {
    super.initState();
    _scheduleIdle();
  }

  @override
  void didUpdateWidget(DashboardMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.amountsHidden != widget.amountsHidden) {
      _playing = (motion: OcMotion.hide, reversed: !widget.amountsHidden);
    } else if (!widget.amountsHidden &&
        oldWidget.mood != widget.mood &&
        oldWidget.mood != BudgetMood.none &&
        widget.mood == BudgetMood.exceeded) {
      _playing = (motion: OcMotion.crack, reversed: false);
    }
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    super.dispose();
  }

  void _scheduleIdle() {
    _idleTimer?.cancel();
    _idleTimer = Timer(Duration(seconds: 8 + _random.nextInt(8)), () {
      if (!mounted) return;
      if (TickerMode.valuesOf(context).enabled) _blink();
      _scheduleIdle();
    });
  }

  /// Blinking would contradict the covered eyes and the cracked shell.
  void _blink() {
    final calm =
        widget.mood == BudgetMood.none || widget.mood == BudgetMood.safe;
    if (!calm || widget.amountsHidden || _playing != null) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    setState(() => _playing = (motion: OcMotion.idle, reversed: false));
  }

  @override
  Widget build(BuildContext context) {
    final playing = _playing;
    return ExcludeSemantics(
      child: GestureDetector(
        onTap: _blink,
        child: AnimatedSwitcher(
          duration: AppDurations.fast,
          child: playing == null
              ? OcMascot(
                  widget.amountsHidden ? OcPose.moodHidden : widget.mood.pose,
                  key: ValueKey((widget.mood, widget.amountsHidden)),
                  size: widget.size,
                )
              : OcMotionPlayer(
                  playing.motion,
                  key: ValueKey(playing),
                  reversed: playing.reversed,
                  size: widget.size,
                  onCompleted: () => setState(() => _playing = null),
                ),
        ),
      ),
    );
  }
}
