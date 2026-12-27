import 'package:flutter_map/flutter_map.dart' show MapCamera;
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';

Offset _centerOf(WarRoomDistrict district, MapCamera camera) =>
    camera.latLngToScreenOffset(LatLng(district.lat!, district.lon!));

double _radiusOf(WarRoomDistrict district) =>
    districtRadius(district.openTasks, affected: district.affected);

/// The district whose circle is nearest to a tap, or null when none is near.
WarRoomDistrict? districtAt(
  Offset tap,
  Iterable<WarRoomDistrict> districts,
  MapCamera camera,
) {
  WarRoomDistrict? nearest;
  var best = kDistrictTapSlop;
  for (final district in districts) {
    // To the edge, so that a small circle on the rim of a big one can be hit too
    final distance =
        (_centerOf(district, camera) - tap).distance - _radiusOf(district);
    if (distance <= best) {
      best = distance;
      nearest = district;
    }
  }
  return nearest;
}

/// The circles; the last of [districts] is on top.
class CircleLayer extends StatelessWidget {
  final List<WarRoomDistrict> districts;
  final Color color;
  final String? selectedId;

  const CircleLayer({
    super.key,
    required this.districts,
    required this.color,
    required this.selectedId,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _CirclePainter(
      districts,
      color,
      selectedId,
      MapCamera.of(context),
    ),
  );
}

class _CirclePainter extends CustomPainter {
  final List<WarRoomDistrict> districts;
  final Color levelColor;
  final String? selectedId;
  final MapCamera camera;

  _CirclePainter(this.districts, this.levelColor, this.selectedId, this.camera);

  @override
  void paint(Canvas canvas, Size size) {
    for (final district in districts) {
      final isSelected = district.id == selectedId;
      final color = district.affected ? levelColor : kUnaffectedColor;
      final center = _centerOf(district, camera);
      final radius = _radiusOf(district);
      final opacity = switch ((district.affected, isSelected)) {
        (false, _) => 0.35,
        (true, false) => 0.55,
        (true, true) => 0.75,
      };
      canvas
        ..drawCircle(
          center,
          radius,
          Paint()..color = color.withValues(alpha: opacity),
        )
        ..drawCircle(
          center,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSelected ? 3 : 1.5
            ..color = isSelected ? kSelectedColor : color,
        );
    }
  }

  @override
  bool shouldRepaint(_CirclePainter old) =>
      districts != old.districts ||
      levelColor != old.levelColor ||
      selectedId != old.selectedId ||
      camera != old.camera;
}

/// Rings that grow out of the affected districts like water. One endless animation for all, so a
/// poll never restarts it.
class RippleLayer extends StatefulWidget {
  final List<WarRoomDistrict> districts;
  final Color color;

  const RippleLayer({super.key, required this.districts, required this.color});

  @override
  State<RippleLayer> createState() => _RippleLayerState();
}

class _RippleLayerState extends State<RippleLayer>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: kRippleDuration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox();
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _RipplePainter(
          widget.districts,
          widget.color,
          MapCamera.of(context),
          _controller,
        ),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  final List<WarRoomDistrict> districts;
  final Color color;
  final MapCamera camera;
  final Animation<double> animation;

  _RipplePainter(this.districts, this.color, this.camera, this.animation)
    : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    for (final district in districts) {
      final center = _centerOf(district, camera);
      final radius = _radiusOf(district);
      for (var ring = 0; ring < kRippleRings; ring++) {
        final t = kRippleCurve.transform(
          (animation.value + ring / kRippleRings) % 1,
        );
        final scale = 1 + (rippleScale(radius) - 1) * t;
        canvas.drawCircle(
          center,
          radius * scale,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5 * scale
            ..color = color.withValues(alpha: 0.7 * (1 - t)),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) =>
      districts != old.districts || color != old.color || camera != old.camera;
}
