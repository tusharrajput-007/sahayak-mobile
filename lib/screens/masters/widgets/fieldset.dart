import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A framed group of fields with its title in the top line of the frame.
class Fieldset extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const Fieldset({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Container(
        margin: const EdgeInsets.only(top: 10), // half the title
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        decoration: BoxDecoration(
          border: Border.all(color: context.colors.border),
          borderRadius: BorderRadius.circular(kRadiusLg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: children,
        ),
      ),
      Positioned(
        left: 16,
        child: Container(
          color: context.colors.background,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(title, style: kTextSm.medium),
        ),
      ),
    ],
  );
}
