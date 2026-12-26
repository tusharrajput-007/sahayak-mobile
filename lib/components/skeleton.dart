import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Fades its child to half and back, every 2 seconds (Tailwind "animate-pulse").
class Pulse extends StatefulWidget {
  final Widget child;

  const Pulse({super.key, required this.child});

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: kPulse ~/ 2,
  );
  late final _opacity = _controller
      .drive(CurveTween(curve: const Cubic(0.4, 0, 0.6, 1)))
      .drive(Tween(begin: 1.0, end: 0.5));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context)
        ? _controller.stop()
        : _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _opacity, child: widget.child);
}

/// A grey bar in the place of something that is loading.
class Skeleton extends StatelessWidget {
  final double height;
  final double? width;

  /// Part of the available width, e.g. 0.5; instead of [width].
  final double? widthFactor;

  const Skeleton({
    super.key,
    required this.height,
    this.width,
    this.widthFactor,
  });

  @override
  Widget build(BuildContext context) {
    final bar = Pulse(
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: context.colors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(kRadiusMd),
        ),
      ),
    );
    if (widthFactor == null) return bar;
    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: bar,
    );
  }
}
