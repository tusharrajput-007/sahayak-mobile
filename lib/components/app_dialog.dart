import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Opens a dialog the website's way: black behind, fade and zoom from 95%.
/// [AppDialog] adds the small rise.
Future<T?> showAppDialog<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool dismissible = true,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: dismissible,
  barrierLabel: 'Close',
  barrierColor: kOverlayColor,
  transitionDuration: MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : kDialogDuration,
  pageBuilder: (context, _, _) => builder(context),
  transitionBuilder: (context, animation, _, child) {
    final eased = animation.drive(_dialogEase);
    return FadeTransition(
      opacity: eased,
      child: ScaleTransition(
        scale: eased.drive(Tween(begin: 0.95, end: 1)),
        child: child,
      ),
    );
  },
);

final _dialogEase = CurveTween(curve: Curves.ease);

/// The frame of a dialog. On a phone: full width, square corners, buttons below each other with
/// the main one first. On a wide screen: round corners, text at the left, buttons in a row.
class AppDialog extends StatelessWidget {
  final String title;
  final String? description;
  final List<Widget> children;

  /// The main button first.
  final List<Widget> actions;
  final bool showClose;

  /// While a save runs the dialog cannot be closed.
  final bool busy;

  const AppDialog({
    super.key,
    required this.title,
    this.description,
    this.children = const [],
    this.actions = const [],
    this.showClose = true,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= kWideWidth;
    final textAlign = isWide ? TextAlign.start : TextAlign.center;
    final content = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: textAlign,
                  style: kTextLg.semibold,
                ),
              ),
              if (description != null)
                Text(
                  description!,
                  textAlign: textAlign,
                  style: kTextSm.colored(context.colors.mutedForeground),
                ),
            ],
          ),
          ...children,
          if (actions.isNotEmpty)
            isWide
                ? Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: actions.reversed.toList(),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: actions,
                  ),
        ],
      ),
    );

    return PopScope(
      canPop: !busy,
      child: SafeArea(
        child: Padding(
          padding: MediaQuery.viewInsetsOf(context), // stay above the keyboard
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 512),
              child: SlideTransition(
                // Here and not in showAppDialog: 2% of the dialog's height, not the screen's
                position: ModalRoute.of(context)!.animation!
                    .drive(_dialogEase)
                    .drive(
                      Tween(begin: const Offset(0, 0.02), end: Offset.zero),
                    ),
                child: Material(
                  color: context.colors.background,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: context.colors.border),
                    borderRadius: BorderRadius.circular(isWide ? kRadiusLg : 0),
                  ),
                  // The X scrolls along, so it never covers the text
                  child: SingleChildScrollView(
                    child: Stack(
                      children: [
                        content,
                        if (showClose)
                          Positioned(
                            top: 0,
                            right: 0,
                            child: AppIconButton(
                              LucideIcons.x,
                              label: 'Close',
                              color: context.colors.mutedForeground,
                              onPressed: busy
                                  ? null
                                  : () => Navigator.maybePop(context),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks before something that matters. True when the user confirmed and [onConfirm] worked.
/// While [onConfirm] runs the button shows a spinner; its error is shown as a toast.
Future<bool> showConfirm(
  BuildContext context, {
  required String title,
  String? description,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
  Future<void> Function()? onConfirm,
}) async {
  final confirmed = await showAppDialog<bool>(
    context,
    (_) => _ConfirmDialog(
      title: title,
      description: description,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      destructive: destructive,
      onConfirm: onConfirm,
    ),
    dismissible: false,
  );
  return confirmed ?? false;
}

class _ConfirmDialog extends StatefulWidget {
  final String title;
  final String? description;
  final String confirmLabel;
  final String cancelLabel;
  final bool destructive;
  final Future<void> Function()? onConfirm;

  const _ConfirmDialog({
    required this.title,
    required this.description,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.destructive,
    required this.onConfirm,
  });

  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  bool _busy = false;

  Future<void> _confirm() async {
    setState(() => _busy = true);
    var worked = true;
    try {
      await widget.onConfirm?.call();
    } catch (e) {
      worked = false;
      showErrorToast(e);
    }
    // After a logout the login page may already be here instead of this dialog
    if (mounted && ModalRoute.of(context)!.isCurrent) {
      Navigator.pop(context, worked);
    }
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: widget.title,
    description: widget.description,
    showClose: false,
    busy: _busy,
    actions: [
      AppButton(
        widget.confirmLabel,
        kind: widget.destructive ? ButtonKind.destructive : ButtonKind.primary,
        busy: _busy,
        onPressed: _confirm,
      ),
      AppButton(
        widget.cancelLabel,
        kind: ButtonKind.outline,
        onPressed: _busy ? null : () => Navigator.pop(context, false),
      ),
    ],
  );
}
