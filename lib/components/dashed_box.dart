import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A box with a dashed, rounded border.
class DashedBox extends StatelessWidget {
  final Color color;
  final Color? fill;
  final double width;
  final double? height;
  final Widget? child;

  const DashedBox({
    super.key,
    required this.color,
    this.fill,
    this.width = 2,
    this.height,
    this.child,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashPainter(color, fill ?? Colors.transparent, width),
    child: SizedBox(height: height, width: double.infinity, child: child),
  );
}

class _DashPainter extends CustomPainter {
  final Color color;
  final Color fill;
  final double width;

  _DashPainter(this.color, this.fill, this.width);

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(kRadiusLg),
    );
    canvas.drawRRect(box, Paint()..color = fill);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final dash = width * 2 + 1;
    final path = Path()..addRRect(box.deflate(width / 2));
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += dash * 2) {
        canvas.drawPath(metric.extractPath(at, at + dash), line);
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) =>
      color != old.color || fill != old.fill || width != old.width;
}
