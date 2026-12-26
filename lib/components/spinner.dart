import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The website's turning circle, in the colour of the icons around it.
class Spinner extends StatefulWidget {
  final double size;

  const Spinner({super.key, this.size = 16});

  @override
  State<Spinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<Spinner> with SingleTickerProviderStateMixin {
  late final _turns = AnimationController(vsync: this, duration: kSpin);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _turns.stop() : _turns.repeat();
  }

  @override
  void dispose() {
    _turns.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: _turns,
    child: Icon(LucideIcons.loaderCircle, size: widget.size),
  );
}

class FullScreenLoader extends StatelessWidget {
  const FullScreenLoader({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.background,
    child: Center(
      child: Semantics(
        label: 'Loading',
        child: IconTheme.merge(
          data: IconThemeData(color: context.colors.mutedForeground),
          child: const Spinner(size: 24),
        ),
      ),
    ),
  );
}
