import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Slides a panel over the whole app: from the right for forms and details (full width, or
/// [wideWidth] on a wide screen), from the left for the menu ([width]).
Future<T?> showAppSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  double? width,
  double wideWidth = kFormSheetWidth,
  bool fromLeft = false,
}) {
  final still = MediaQuery.disableAnimationsOf(context);
  final edge = BorderSide(color: context.colors.border);
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<T>(
      opaque: false,
      barrierColor: kOverlayColor,
      barrierDismissible: true,
      barrierLabel: 'Close',
      transitionDuration: still ? Duration.zero : kSheetIn,
      reverseTransitionDuration: still ? Duration.zero : kSheetOut,
      pageBuilder: (context, _, _) => Align(
        alignment: fromLeft ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(
          decoration: BoxDecoration(
            border: fromLeft ? Border(right: edge) : Border(left: edge),
            boxShadow: kShadowLg,
          ),
          width:
              width ??
              (MediaQuery.sizeOf(context).width >= kWideWidth
                  ? wideWidth
                  : null),
          child: builder(context),
        ),
      ),
      transitionsBuilder: (context, animation, _, child) => SlideTransition(
        position: animation
            .drive(CurveTween(curve: kEaseInOut))
            .drive(
              Tween(begin: Offset(fromLeft ? -1 : 1, 0), end: Offset.zero),
            ),
        child: child,
      ),
    ),
  );
}

/// The frame of a panel: title bar, scrolling body, optional fixed footer. When it is very low,
/// e.g. above the keyboard of a phone on its side, title bar and footer scroll too.
class AppSheet extends StatelessWidget {
  final String title;
  final String? description;
  final TextStyle descriptionStyle;

  /// Above the title, e.g. a code and badges.
  final Widget? overline;
  final List<Widget> children;
  final double gap;
  final List<Widget> footer;

  const AppSheet({
    super.key,
    required this.title,
    this.description,
    this.descriptionStyle = kTextSm,
    this.overline,
    required this.children,
    this.gap = 20,
    this.footer = const [],
  });

  @override
  Widget build(BuildContext context) {
    final line = BorderSide(color: context.colors.border);
    final header = Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 4, 16),
      decoration: BoxDecoration(border: Border(bottom: line)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                ?overline,
                Semantics(
                  header: true,
                  child: Text(title, style: kTextLg.semibold),
                ),
                if (description != null)
                  // A colour of the style itself wins over grey
                  Text(
                    description!,
                    style: TextStyle(color: context.colors.mutedForeground)
                        .merge(descriptionStyle),
                  ),
              ],
            ),
          ),
          AppIconButton(
            LucideIcons.x,
            label: 'Close',
            color: context.colors.mutedForeground,
            onPressed: () => Navigator.maybePop(context),
          ),
        ],
      ),
    );
    final buttons = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(border: Border(top: line)),
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 8,
        runSpacing: 8,
        children: footer,
      ),
    );
    final shortHeight = MediaQuery.textScalerOf(context)
        .scale(kShortSheetHeight);
    return Scaffold(
      body: SafeArea(
        // On a wide screen the panel stands at the right, away from the left edge
        left: MediaQuery.sizeOf(context).width < kWideWidth,
        child: LayoutBuilder(
          builder: (context, box) {
            final isShort = box.maxHeight < shortHeight;
            final hasFooter = footer.isNotEmpty;
            return Column(
              children: [
                if (!isShort) header,
                // The keys keep the fields and their focus when the keyboard makes it short
                Expanded(
                  key: const ValueKey('scroll'),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        if (isShort) header,
                        Padding(
                          key: const ValueKey('body'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 20,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: gap,
                            children: children,
                          ),
                        ),
                        if (isShort && hasFooter) buttons,
                      ],
                    ),
                  ),
                ),
                if (!isShort && hasFooter) buttons,
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A panel with a form: Cancel and Save below, and "Discard changes?" before closing.
/// Pop the route yourself after a successful save.
class FormSheet extends StatelessWidget {
  final String title;
  final String? description;
  final AppForm form;

  /// Something outside [form] was changed, e.g. a file was added.
  final bool isDirty;
  final bool saving;
  final VoidCallback onSave;
  final String saveLabel;
  final List<Widget> children;

  const FormSheet({
    super.key,
    required this.title,
    this.description,
    required this.form,
    this.isDirty = false,
    required this.saving,
    required this.onSave,
    this.saveLabel = 'Save',
    required this.children,
  });

  Future<void> _askDiscard(BuildContext context) async {
    if (saving) return;
    final discard = await showConfirm(
      context,
      title: 'Discard changes?',
      description: 'Your changes have not been saved.',
      confirmLabel: 'Discard',
      destructive: true,
    );
    if (discard && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: form,
    builder: (context, _) => PopScope(
      canPop: !form.isDirty && !isDirty && !saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _askDiscard(context);
      },
      child: AppSheet(
        title: title,
        description: description,
        footer: [
          AppButton(
            'Cancel',
            kind: ButtonKind.outline,
            onPressed: saving ? null : () => Navigator.maybePop(context),
          ),
          AppButton(saveLabel, busy: saving, onPressed: onSave),
        ],
        children: children,
      ),
    ),
  );
}
