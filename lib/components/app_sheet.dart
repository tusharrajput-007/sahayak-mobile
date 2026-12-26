import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Slides a panel over the whole app: from the right for forms and details (full width),
/// from the left for the menu ([width]).
Future<T?> showAppSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  double? width,
  bool fromLeft = false,
}) {
  final still = MediaQuery.disableAnimationsOf(context);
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
        child: SizedBox(width: width, child: builder(context)),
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

/// The frame of a full screen panel: title bar, scrolling body, optional fixed footer.
class AppSheet extends StatelessWidget {
  final String title;
  final String? description;
  final List<Widget> children;
  final double gap;
  final List<Widget> footer;

  const AppSheet({
    super.key,
    required this.title,
    this.description,
    required this.children,
    this.gap = 20,
    this.footer = const [],
  });

  @override
  Widget build(BuildContext context) {
    final line = BorderSide(color: context.colors.border);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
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
                        Semantics(
                          header: true,
                          child: Text(title, style: kTextLg.semibold),
                        ),
                        if (description != null)
                          Text(
                            description!,
                            style: kTextSm.colored(
                              context.colors.mutedForeground,
                            ),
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
            ),
            Expanded(
              child: SingleChildScrollView(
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
            ),
            if (footer.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                decoration: BoxDecoration(border: Border(top: line)),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: footer,
                ),
              ),
          ],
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
  final bool saving;
  final VoidCallback onSave;
  final String saveLabel;
  final List<Widget> children;

  const FormSheet({
    super.key,
    required this.title,
    this.description,
    required this.form,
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
      canPop: !form.isDirty && !saving,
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
