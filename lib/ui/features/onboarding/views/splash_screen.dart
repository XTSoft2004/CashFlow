import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';

/// Animated fintech splash screen with breathing concentric ripples, elastic
/// logo entrance, staggered typography reveal, and smooth progress indicator.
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
    with TickerProviderStateMixin {
  late final AnimationController _introCtrl;
  late final AnimationController _pulseCtrl;

  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _titleOpacity;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _subtitleOpacity;
  late final Animation<Offset> _subtitleSlide;
  late final Animation<double> _progressAnim;

  @override
  void initState() {
    super.initState();
    _introCtrl = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _logoScale = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.0, 0.42, curve: Curves.easeOutBack),
    );
    _logoOpacity = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.0, 0.28, curve: Curves.easeOut),
    );

    _titleOpacity = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.24, 0.54, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.24, 0.56, curve: Curves.easeOutCubic),
      ),
    );

    _subtitleOpacity = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.38, 0.68, curve: Curves.easeOut),
    );
    _subtitleSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.38, 0.70, curve: Curves.easeOutCubic),
      ),
    );

    _progressAnim = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.20, 0.96, curve: Curves.easeInOutCubic),
    );

    _introCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onFinished();
      }
    });
    _introCtrl.forward();
  }

  @override
  void dispose() {
    _introCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.lightSoftSurface,
              AppColors.lightCanvas,
              AppColors.lightCard,
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: -70,
                right: -50,
                child: _AmbientGlowOrb(
                  size: 220,
                  color: scheme.primary.withValues(alpha: 0.10),
                ),
              ),
              Positioned(
                bottom: -80,
                left: -60,
                child: _AmbientGlowOrb(
                  size: 240,
                  color: AppColors.incomeFor(context).withValues(alpha: 0.08),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 170,
                        height: 170,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            AnimatedBuilder(
                              animation: _pulseCtrl,
                              builder: (context, _) {
                                return CustomPaint(
                                  size: const Size(170, 170),
                                  painter: _RippleRingPainter(
                                    progress: _pulseCtrl.value,
                                    color: scheme.primary,
                                  ),
                                );
                              },
                            ),
                            FadeTransition(
                              opacity: _logoOpacity,
                              child: ScaleTransition(
                                scale: _logoScale,
                                child: AnimatedBuilder(
                                  animation: _pulseCtrl,
                                  builder: (context, child) {
                                    final floatDy =
                                        math.sin(_pulseCtrl.value * math.pi * 2) *
                                        3.5;
                                    return Transform.translate(
                                      offset: Offset(0, floatDy),
                                      child: child,
                                    );
                                  },
                                  child: Container(
                                    width: 108,
                                    height: 108,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(28),
                                      border: Border.all(
                                        color: scheme.primary
                                            .withValues(alpha: 0.16),
                                        width: 1.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: scheme.primary
                                              .withValues(alpha: 0.16),
                                          blurRadius: 28,
                                          offset: const Offset(0, 12),
                                        ),
                                      ],
                                    ),
                                    child: Image.asset(
                                      'assets/branding/cashflow_logo.png',
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) => Icon(
                                        Icons.account_balance_wallet_rounded,
                                        size: 48,
                                        color: scheme.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const AppGap.sm(),
                      FadeTransition(
                        opacity: _titleOpacity,
                        child: SlideTransition(
                          position: _titleSlide,
                          child: Text(
                            'CashFlow',
                            style: textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.heroSurface,
                              letterSpacing: -0.7,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      FadeTransition(
                        opacity: _subtitleOpacity,
                        child: SlideTransition(
                          position: _subtitleSlide,
                          child: Text(
                            'Quản lý thu chi & ví thông minh',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: AppSpacing.xl,
                right: AppSpacing.xl,
                bottom: AppSpacing.lg,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _progressAnim,
                      builder: (context, _) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: LinearProgressIndicator(
                            value: _progressAnim.value,
                            minHeight: 5,
                            backgroundColor:
                                scheme.primary.withValues(alpha: 0.12),
                            color: scheme.primary,
                          ),
                        );
                      },
                    ),
                    const AppGap.xs(),
                    FadeTransition(
                      opacity: _subtitleOpacity,
                      child: Text(
                        'Đang đồng bộ dữ liệu...',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AmbientGlowOrb extends StatelessWidget {
  const _AmbientGlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

class _RippleRingPainter extends CustomPainter {
  const _RippleRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2;
    const minR = 54.0;

    for (var i = 0; i < 2; i++) {
      final t = (progress + i * 0.5) % 1.0;
      final r = minR + (maxR - minR) * t;
      final alpha = (1.0 - t) * 0.22;
      final paint = Paint()
        ..color = color.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RippleRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
