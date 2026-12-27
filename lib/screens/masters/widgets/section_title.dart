import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The heading of a part of the form.
class SectionTitle extends StatelessWidget {
  final String title;
  final String description;

  const SectionTitle(this.title, this.description, {super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(header: true, child: Text(title, style: kTextSm.medium)),
      MutedText(description),
    ],
  );
}
