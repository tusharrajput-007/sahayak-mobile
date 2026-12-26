import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/open_link.dart';

class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final style = kTextXs.colored(context.colors.mutedForeground);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          CompanyCredit(style: style),
          Text(kTechnicalSupport, style: style),
        ],
      ),
    );
  }
}

/// "Developed and maintained by Velocity…"; a tap opens the company's website.
class CompanyCredit extends StatelessWidget {
  final TextStyle style;
  final TextStyle? linkStyle;

  const CompanyCredit({super.key, required this.style, this.linkStyle});

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: GestureDetector(
      onTap: () => openLink(kCompanyUrl),
      child: Text.rich(
        TextSpan(
          text: kMaintainedBy,
          style: style,
          children: [
            TextSpan(
              text: kCompanyName,
              style: (linkStyle ?? const TextStyle()).copyWith(
                decoration: TextDecoration.underline,
                decorationColor: linkStyle?.color ?? style.color,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
