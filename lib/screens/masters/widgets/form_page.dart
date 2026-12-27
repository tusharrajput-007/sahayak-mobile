import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/components/layout/masters_tabs.dart';
import 'package:sahayak_mobile/screens/masters/widgets/back_link.dart';

/// A form that is a whole page: back link, title, the fields on a card, Cancel and Save.
/// Leaving with changes asks "Discard changes?".
class FormPage extends StatelessWidget {
  final String title;
  final String description;
  final String backLabel;

  /// Opens the page before this one; [isBack] = with Android's back.
  final void Function({required bool isBack}) onLeave;
  final AppForm form;
  final bool saving;
  final VoidCallback onSave;
  final List<Widget> children;

  const FormPage({
    super.key,
    required this.title,
    required this.description,
    required this.backLabel,
    required this.onLeave,
    required this.form,
    required this.saving,
    required this.onSave,
    required this.children,
  });

  Future<void> _leave(BuildContext context, {bool isBack = false}) async {
    if (saving) return;
    if (form.isDirty) {
      final discard = await showConfirm(
        context,
        title: 'Discard changes?',
        description: 'Your changes have not been saved.',
        confirmLabel: 'Discard',
        destructive: true,
      );
      if (!discard || !context.mounted) return;
    }
    onLeave(isBack: isBack);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _leave(context, isBack: true);
    },
    child: AppPage(
      banner: const MastersTabs(),
      children: [
        BackLink(backLabel, onPressed: () => _leave(context)),
        PageHeader(title: title, description: description),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 20,
                  children: children,
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AppButton(
                      'Cancel',
                      kind: ButtonKind.outline,
                      onPressed: saving ? null : () => _leave(context),
                    ),
                    AppButton('Save', busy: saving, onPressed: onSave),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
