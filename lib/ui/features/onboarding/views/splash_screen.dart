import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/app_progress_bar.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/atoms/spiral_backdrop.dart';

/// Indigo splash continuing the native launch screen: Ốc walks along the
/// golden progress rail, then the app opens.
class CashFlowSplashScreen extends StatefulWidget {
  const CashFlowSplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 1650),
  });

  final VoidCallback onFinished;
  final Duration duration;

  @override
  State<CashFlowSplashScreen> createState() => _CashFlowSplashScreenState();
}

class _CashFlowSplashScreenState extends State<CashFlowSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.05, 0.96, curve: Curves.easeInOutCubic),
  );

  @override
  void initState() {
    super.initState();
    _controller
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          widget.onFinished();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.heroSurface,
        body: SpiralBackdrop(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const OcMascot(OcPose.splash, size: 220),
                            const AppGap.sm(),
                            Text(
                              'CashFlow',
                              style: textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.heroOnSurface,
                                letterSpacing: -1,
                              ),
                            ),
                            const AppGap.xxs(),
                            Text(
                              'Quản lý thu chi & ví thông minh',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyLarge?.copyWith(
                                color: AppColors.heroMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _WalkingProgress(progress: _progress),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WalkingProgress extends StatelessWidget {
  const _WalkingProgress({required this.progress});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      child: const OcMotionPlayer(OcMotion.walk, size: 64, loop: true),
      builder: (context, walker) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment(progress.value * 2 - 1, 0),
            child: walker,
          ),
          AppProgressBar(
            value: progress.value,
            height: 10,
            color: AppColors.gold,
          ),
        ],
      ),
    );
  }
}
