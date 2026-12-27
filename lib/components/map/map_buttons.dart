import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Zoom in, zoom out and, with [onReset], back to the whole view. A null zoom = at its end.
class MapButtons extends StatelessWidget {
  final double size;
  final VoidCallback? onZoomIn;
  final VoidCallback? onZoomOut;
  final VoidCallback? onReset;

  const MapButtons({
    super.key,
    required this.size,
    required this.onZoomIn,
    required this.onZoomOut,
    this.onReset,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.card,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: context.colors.border),
      borderRadius: BorderRadius.circular(kRadiusLg),
    ),
    child: SizedBox(
      width: size,
      child: Column(
        children: [
          _button('Zoom in', LucideIcons.plus, onZoomIn),
          const Divider(),
          _button('Zoom out', LucideIcons.minus, onZoomOut),
          if (onReset != null) ...[
            const Divider(),
            _button(
              'Reset view: show all districts',
              LucideIcons.locateFixed,
              onReset,
            ),
          ],
        ],
      ),
    ),
  );

  Widget _button(String label, IconData icon, VoidCallback? onTap) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(
          dimension: size,
          child: Opacity(
            opacity: onTap == null ? 0.4 : 1,
            child: Icon(icon, size: 14),
          ),
        ),
      ),
    ),
  );
}
