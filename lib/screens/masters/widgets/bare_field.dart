import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// An AppField without the label above: for a control that has its own.
class BareField extends StatelessWidget {
  final AppForm form;
  final String name;
  final Widget child;

  const BareField({
    super.key,
    required this.form,
    required this.name,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: form,
    builder: (context, _) {
      final error = form.errorOf(name);
      return Focus(
        focusNode: form.nodeOf(name),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            child,
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: kTextHelp.medium.colored(context.colors.destructive),
                ),
              ),
          ],
        ),
      );
    },
  );
}
