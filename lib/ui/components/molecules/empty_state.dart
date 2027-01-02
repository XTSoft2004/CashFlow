import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';

/// Empty or informational state: Ốc acting out the situation, one line of
/// what is going on, and an optional way forward.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.pose,
    required this.title,
    this.subtitle,
    this.action,
    this.mascotSize = 168,
  });

  final OcPose pose;
  final String title;
  final String? subtitle;
  final Widget? action;
  final double mascotSize;

  @override
  Widget build(BuildContext context) {
    return _StateLayout(
      visual: OcMascot(pose, size: mascotSize),
      title: title,
      subtitle: subtitle,
      action: action,
    );
  }
}

/// Load failure with a retry button; Ốc plugs the cable back in on retry.
class LoadErrorState extends StatefulWidget {
  const LoadErrorState({
    super.key,
    required this.title,
    required this.onRetry,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onRetry;

  @override
  State<LoadErrorState> createState() => _LoadErrorStateState();
}

class _LoadErrorStateState extends State<LoadErrorState> {
  bool _reconnecting = false;

  void _retry() {
    setState(() => _reconnecting = true);
    widget.onRetry();
  }

  @override
  Widget build(BuildContext context) {
    return _StateLayout(
      visual: _reconnecting
          ? OcMotionPlayer(
              OcMotion.reconnect,
              size: 168,
              onCompleted: () => setState(() => _reconnecting = false),
            )
          : const OcMascot(OcPose.errorLoad, size: 168),
      title: widget.title,
      subtitle: widget.subtitle,
      action: FilledButton(onPressed: _retry, child: const Text('Thử lại')),
    );
  }
}

class _StateLayout extends StatelessWidget {
  const _StateLayout({
    required this.visual,
    required this.title,
    this.subtitle,
    this.action,
  });

  final Widget visual;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: AppSpacing.pagePadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            visual,
            const AppGap.xs(),
            Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const AppGap.xxs(),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  subtitle!,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            if (action != null) ...[const AppGap.md(), action!],
          ],
        ),
      ),
    );
  }
}
