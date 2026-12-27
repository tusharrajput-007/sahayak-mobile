import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/screens/login/login_constants.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';

/// The map of Assam behind the login form: it zooms out once, then drifts slowly.
class LoginMap extends StatefulWidget {
  const LoginMap({super.key});

  @override
  State<LoginMap> createState() => _LoginMapState();
}

class _LoginMapState extends State<LoginMap> with TickerProviderStateMixin {
  late final _intro = AnimationController(vsync: this, duration: kLoginIntro);
  late final _introCurve = CurvedAnimation(
    parent: _intro,
    curve: kLoginIntroCurve,
  );
  late final _drift = AnimationController(
    vsync: this,
    duration: kMapDrift,
    value: kMapDriftStart,
  );
  bool _isRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isRequested) return;
    _isRequested = true;
    _start();
  }

  /// Waits for the image, so the zoom never plays on an empty panel. Without the image only
  /// the blue shows.
  Future<void> _start() async {
    var isLoaded = true;
    await precacheImage(
      kLoginMapImage,
      context,
      onError: (_, _) => isLoaded = false,
    );
    if (!mounted || !isLoaded) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
      _drift.value = 0;
    } else {
      _intro.forward();
      _drift.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _introCurve.dispose();
    _intro.dispose();
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ColoredBox(
      color: kBlue800,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FadeTransition(
            opacity: _introCurve,
            child: ScaleTransition(
              scale: Tween(
                begin: kLoginIntroScale,
                end: 1.0,
              ).animate(_introCurve),
              child: Stack(
                children: [
                  Positioned(
                    left: -kMapOverhang.left,
                    top: -kMapOverhang.top,
                    right: -kMapOverhang.right,
                    bottom: -kMapOverhang.bottom,
                    child: _Drift(
                      animation: _drift,
                      child: const RepaintBoundary(
                        child: Image(image: kLoginMapImage, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final wash in context.isDark ? kMapWashesDark : kMapWashesLight)
            DecoratedBox(decoration: BoxDecoration(gradient: wash)),
        ],
      ),
    ),
  );
}

class _Drift extends AnimatedWidget {
  final Widget child;

  const _Drift({required Animation<double> animation, required this.child})
    : super(listenable: animation);

  @override
  Widget build(BuildContext context) {
    final t = Curves.easeInOut.transform(
      (listenable as Animation<double>).value,
    );
    return Transform.translate(
      offset: kMapDriftOffset * t,
      child: Transform.scale(scale: 1 + (kMapDriftScale - 1) * t, child: child),
    );
  }
}
