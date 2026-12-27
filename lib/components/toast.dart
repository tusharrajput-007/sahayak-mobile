import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

enum ToastKind { success, error, warning, info }

// Fill, border and text of the website's toast library (sonner "richColors")
const _light = {
  ToastKind.success: (0xFFECFDF3, 0xFFD3FDE5, 0xFF008A2E),
  ToastKind.error: (0xFFFFF0F0, 0xFFFFE0E1, 0xFFE60000),
  ToastKind.warning: (0xFFFFFCF0, 0xFFFDF5D3, 0xFFDC7609),
  ToastKind.info: (0xFFF0F8FF, 0xFFD3E0FD, 0xFF0973DC),
};
const _dark = {
  ToastKind.success: (0xFF001F0F, 0xFF003D1C, 0xFF59F3A6),
  ToastKind.error: (0xFF2D0607, 0xFF4D0408, 0xFFFF9EA1),
  ToastKind.warning: (0xFF1D1F00, 0xFF3D3D00, 0xFFF3CF58),
  ToastKind.info: (0xFF000D1F, 0xFF00113D, 0xFF5896F3),
};
const _icons = {
  ToastKind.success: LucideIcons.circleCheck,
  ToastKind.error: LucideIcons.circleAlert,
  ToastKind.warning: LucideIcons.triangleAlert,
  ToastKind.info: LucideIcons.info,
};

class _Toast {
  final String message;
  final ToastKind kind;

  _Toast(this.message, this.kind);
}

final _toasts = ValueNotifier<List<_Toast>>(const []);

/// Shows a message at the bottom of the screen, above every page and sheet.
void showToast(
  String message, {
  ToastKind kind = ToastKind.success,
  Duration duration = kToastDuration,
}) {
  final toast = _Toast(message, kind);
  final all = [..._toasts.value, toast];
  _toasts.value = all.length > kMaxToasts ? all.sublist(1) : all;
  Timer(duration, () => _dismiss(toast));
}

void showErrorToast(Object error) =>
    showToast(errorDetail(error), kind: ToastKind.error);

void _dismiss(_Toast toast) =>
    _toasts.value = [..._toasts.value.where((t) => t != toast)];

/// Wraps the whole app once, in main.dart.
class ToastHost extends StatelessWidget {
  final Widget child;

  const ToastHost({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      Positioned(
        left: 16,
        right: 16,
        bottom:
            16 +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.viewPaddingOf(context).bottom,
        child: ValueListenableBuilder(
          valueListenable: _toasts,
          builder: (context, toasts, _) => Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 14,
            children: [
              for (final toast in toasts)
                _ToastCard(toast, key: ObjectKey(toast)),
            ],
          ),
        ),
      ),
    ],
  );
}

class _ToastCard extends StatelessWidget {
  final _Toast toast;

  const _ToastCard(this.toast, {super.key});

  @override
  Widget build(BuildContext context) {
    final (fill, border, text) = (context.isDark ? _dark : _light)[toast.kind]!;
    final color = Color(text);
    return TweenAnimationBuilder(
      tween: Tween(begin: 1.0, end: 0.0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 400),
      curve: Curves.ease,
      builder: (context, hidden, child) => Opacity(
        opacity: 1 - hidden,
        child: FractionalTranslation(
          translation: Offset(0, hidden),
          child: child,
        ),
      ),
      child: Semantics(
        liveRegion: true,
        child: Material(
          type: MaterialType.transparency,
          child: Container(
            padding: const EdgeInsets.only(left: 16),
            decoration: BoxDecoration(
              color: Color(fill),
              border: Border.all(color: Color(border)),
              borderRadius: BorderRadius.circular(kRadiusMd),
              boxShadow: kShadowLg,
            ),
            child: Row(
              spacing: 6,
              children: [
                Icon(_icons[toast.kind], color: color),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      toast.message,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        fontWeight: FontWeight.w500,
                        color: color,
                      ),
                    ),
                  ),
                ),
                // Not AppIconButton: its tooltip needs a Navigator, which is below this
                Semantics(
                  button: true,
                  label: 'Close toast',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _dismiss(toast),
                    child: SizedBox.square(
                      dimension: kTapSize,
                      child: Icon(LucideIcons.x, size: 14, color: color),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
