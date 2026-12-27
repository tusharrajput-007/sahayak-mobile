import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/open_link.dart';

/// OpenStreetMap asks for this wherever its tiles are shown.
class MapCredit extends StatelessWidget {
  const MapCredit({super.key});

  @override
  Widget build(BuildContext context) {
    final style = kText2xs.copyWith(height: 1.4).colored(kMapCreditColor);
    return Align(
      alignment: Alignment.bottomRight,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openLink(kMapCreditUrl),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          color: Colors.white.withValues(alpha: 0.8),
          child: Text.rich(
            TextSpan(
              text: '© ',
              style: style,
              children: [
                TextSpan(
                  text: 'OpenStreetMap',
                  style: style.colored(kMapCreditLinkColor),
                ),
                const TextSpan(text: ' contributors'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
