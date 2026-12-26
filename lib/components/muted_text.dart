import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Grey side text, 14 px unless a [style] says otherwise.
class MutedText extends StatelessWidget {
  final String text;
  final TextStyle style;

  const MutedText(this.text, {super.key, this.style = kTextSm});

  @override
  Widget build(BuildContext context) =>
      Text(text, style: style.colored(context.colors.mutedForeground));
}
