import 'package:flutter/foundation.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/toggles.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _lightMap = ValueNotifier(false);

/// True = no background map, only the circles. Remembered on the phone.
ValueListenable<bool> get lightMap => _lightMap;

Future<void> loadLightMap() async {
  final preferences = await SharedPreferences.getInstance();
  _lightMap.value = preferences.getBool(kLightMapKey) ?? false;
}

Future<void> _setLightMap(bool isOn) async {
  _lightMap.value = isOn;
  final preferences = await SharedPreferences.getInstance();
  await preferences.setBool(kLightMapKey, isOn);
}

class LightMapSwitch extends StatelessWidget {
  const LightMapSwitch({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _lightMap,
    builder: (context, isOn, _) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Icon(
          LucideIcons.layers,
          size: 14,
          color: context.colors.mutedForeground,
        ),
        Flexible(
          child: ExcludeSemantics(
            child: GestureDetector(
              onTap: () => _setLightMap(!isOn),
              child: const MutedText(
                'Hide background map (slow internet)',
                style: kTextXs,
              ),
            ),
          ),
        ),
        AppSwitch(
          value: isOn,
          onChanged: _setLightMap,
          label: 'Hide background map (slow internet): shows only the district circles.',
        ),
      ],
    ),
  );
}
