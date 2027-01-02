import 'package:flutter/widgets.dart';

/// Four-frame animations of Ốc. Each asset is a 2×2 sheet read left to right,
/// top to bottom. [duration] covers all four frames.
enum OcMotion {
  save('save', 600),
  income('income', 800),
  expenseBig('expense_big', 800),
  qrSuccess('qr_success', 700),
  budgetSet('budget_set', 700),
  delete('delete', 600),
  photo('photo', 600),
  pin('pin', 600),
  write('write', 900),
  recurring('recurring', 800),
  sync('sync', 900),
  import('import', 900),
  walk('walk', 560),
  unlock('unlock', 600),
  hide('hide', 300),
  swapShell('swap_shell', 700),
  idle('idle', 900),
  crack('crack', 800),
  celebrate('celebrate', 1000),
  reconnect('reconnect', 600);

  const OcMotion(this._file, this._ms);

  static const frameCount = 4;

  final String _file;
  final int _ms;

  String get asset => 'assets/anim/$_file.webp';
  Duration get duration => Duration(milliseconds: _ms);
}

/// Shows one frame of an [OcMotion] sheet.
class OcMotionFrame extends StatelessWidget {
  const OcMotionFrame({
    super.key,
    required this.motion,
    required this.frame,
    this.size = 160,
  });

  final OcMotion motion;
  final int frame;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment(
            frame.isEven ? -1 : 1,
            frame < 2 ? -1 : 1,
          ),
          minWidth: size * 2,
          maxWidth: size * 2,
          minHeight: size * 2,
          maxHeight: size * 2,
          child: Image.asset(
            motion.asset,
            fit: BoxFit.fill,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// Plays an [OcMotion] once, or repeatedly while [loop] is true. Honours the
/// system reduce-motion setting by resting on a single frame.
class OcMotionPlayer extends StatefulWidget {
  const OcMotionPlayer(
    this.motion, {
    super.key,
    this.size = 160,
    this.loop = false,
    this.reversed = false,
    this.onCompleted,
  });

  final OcMotion motion;
  final double size;
  final bool loop;
  final bool reversed;
  final VoidCallback? onCompleted;

  @override
  State<OcMotionPlayer> createState() => _OcMotionPlayerState();
}

class _OcMotionPlayerState extends State<OcMotionPlayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.motion.duration,
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onCompleted?.call();
    });
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _controller.stop();
      _started = false;
      // Callers waiting for the end still need to hear it, after this build.
      if (!widget.loop) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _controller.value = 1;
        });
      }
      return;
    }
    if (_started) return;
    _started = true;
    widget.loop ? _controller.repeat() : _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(OcMotionPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.motion == widget.motion &&
        oldWidget.loop == widget.loop &&
        oldWidget.reversed == widget.reversed) {
      return;
    }
    _controller.duration = widget.motion.duration;
    if (_started) {
      widget.loop ? _controller.repeat() : _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          const last = OcMotion.frameCount - 1;
          final step = (_controller.value * OcMotion.frameCount).floor().clamp(
            0,
            last,
          );
          return OcMotionFrame(
            motion: widget.motion,
            frame: widget.reversed ? last - step : step,
            size: widget.size,
          );
        },
      ),
    );
  }
}
