import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

// The small movements of the board, with the website's values (index.css, tailwind.config.ts).

const _degree = pi / 180;

/// A short movement of a widget that returns to its place.
enum Motion {
  /// All cards once per app start, to show that they can be dragged.
  nudge(kCardNudge, kCardNudgeDelay),

  /// The card that was just dropped.
  settle(kCardSettle),

  /// The count of the column it was dropped on.
  pop(kCountPop);

  final Duration duration;
  final Duration delay;

  const Motion(this.duration, [this.delay = Duration.zero]);

  Matrix4 at(double t) => switch (this) {
    nudge => Matrix4.rotationZ(
      _nudgeTurn.transform(t) * _degree,
    )..leftTranslateByDouble(0, _nudgeRise.transform(t), 0, 1),
    settle => _scaled(_settleScale.transform(t)),
    pop => _scaled(_popScale.transform(t)),
  };
}

Matrix4 _scaled(double scale) => Matrix4.diagonal3Values(scale, scale, 1);

/// Values at times from 0 to 1, with [curve] between each two, like CSS keyframes.
TweenSequence<double> _keyframes(
  List<(double time, double value)> frames,
  Curve curve,
) => TweenSequence([
  for (var i = 1; i < frames.length; i++)
    TweenSequenceItem(
      tween: Tween(
        begin: frames[i - 1].$2,
        end: frames[i].$2,
      ).chain(CurveTween(curve: curve)),
      weight: frames[i].$1 - frames[i - 1].$1,
    ),
]);

final _nudgeTurn = _keyframes([
  (0, 0),
  (0.25, -2),
  (0.6, 1.5),
  (1, 0),
], Curves.easeInOut);
final _nudgeRise = _keyframes([
  (0, 0),
  (0.25, -2),
  (0.6, -2),
  (1, 0),
], Curves.easeInOut);
final _settleScale = _keyframes([
  (0, 1.04),
  (0.55, 0.98),
  (1, 1),
], Curves.easeOut);
final _popScale = _keyframes([(0, 1), (0.4, 1.35), (1, 1)], Curves.easeOut);

/// Plays [motion] once each time it is set; null = at rest.
class PlayMotion extends StatefulWidget {
  final Motion? motion;
  final Widget child;

  const PlayMotion(this.motion, {super.key, required this.child});

  @override
  State<PlayMotion> createState() => _PlayMotionState();
}

class _PlayMotionState extends State<PlayMotion>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);
  Motion? _playing;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _play();
  }

  @override
  void didUpdateWidget(PlayMotion old) {
    super.didUpdateWidget(old);
    if (old.motion != widget.motion) _play();
  }

  void _play() {
    final motion = widget.motion;
    // Without a new motion the running one plays to its end
    if (motion == null || motion == _playing) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _playing = motion;
    _controller.duration = motion.delay + motion.duration;
    _controller.forward(from: 0).whenComplete(() => _playing = null);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) {
      final motion = _playing;
      if (motion == null || !_controller.isAnimating) return child!;
      final passed = _controller.duration! * _controller.value - motion.delay;
      final t = passed.inMicroseconds / motion.duration.inMicroseconds;
      return Transform(
        alignment: Alignment.center,
        transform: motion.at(t.clamp(0, 1)),
        child: child,
      );
    },
    child: widget.child,
  );
}

/// The dragged card: picked up like a paper card, tilted and with a big shadow.
class LiftedCard extends StatelessWidget {
  final Widget child;

  const LiftedCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: 0.0, end: 1.0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : kCardLift,
    curve: Curves.easeOut,
    builder: (context, lift, child) => Transform.rotate(
      angle: 2.5 * _degree * lift,
      child: Transform.scale(scale: 1 + 0.04 * lift, child: child),
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(kRadiusLg),
        boxShadow: const [
          BoxShadow(
            offset: Offset(0, 25),
            blurRadius: 50,
            spreadRadius: -12,
            color: Color(0x40000000),
          ),
        ],
      ),
      child: child,
    ),
  );
}
