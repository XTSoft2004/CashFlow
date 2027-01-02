import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';

/// Brief, non-blocking celebration of a finished action. The app underneath
/// keeps receiving touches, and the first touch anywhere dismisses it.
abstract final class OcReaction {
  static OverlayEntry? _current;

  static void show(
    BuildContext context,
    OcMotion motion, {
    required String message,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    dismiss();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _OcReactionView(
        motion: motion,
        message: message,
        onDone: () {
          if (_current == entry) dismiss();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }

  static void dismiss() {
    final entry = _current;
    _current = null;
    if (entry != null && entry.mounted) entry.remove();
    entry?.dispose();
  }
}

class _OcReactionView extends StatefulWidget {
  const _OcReactionView({
    required this.motion,
    required this.message,
    required this.onDone,
  });

  final OcMotion motion;
  final String message;
  final VoidCallback onDone;

  @override
  State<_OcReactionView> createState() => _OcReactionViewState();
}

class _OcReactionViewState extends State<_OcReactionView>
    with SingleTickerProviderStateMixin {
  static const _enter = Duration(milliseconds: 160);
  static const _hold = Duration(milliseconds: 420);

  late final Duration _total = _enter + widget.motion.duration + _hold;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _total,
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    });

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final enterEnd = _enter.inMilliseconds / _total.inMilliseconds;
    final fadeIn = CurvedAnimation(
      parent: _controller,
      curve: Interval(0, enterEnd, curve: Curves.easeOut),
    );
    final pop = Tween<double>(begin: still ? 1 : 0.7, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0, enterEnd, curve: Curves.easeOutBack),
      ),
    );

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => widget.onDone(),
      child: IgnorePointer(
        child: Center(
          child: FadeTransition(
            opacity: fadeIn,
            child: ScaleTransition(
              scale: pop,
              child: _ReactionCard(
                motion: widget.motion,
                message: widget.message,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReactionCard extends StatelessWidget {
  const _ReactionCard({required this.motion, required this.message});

  final OcMotion motion;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: 220,
        margin: const EdgeInsets.all(AppSpacing.md),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: AppColors.ink, width: AppStroke.bold),
          boxShadow: AppShadows.elevated(true),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OcMotionPlayer(motion, size: 156),
            const AppGap.xs(),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
