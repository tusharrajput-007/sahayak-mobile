import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light, dark or the phone's own setting; the choice is saved.
class ThemeController extends ChangeNotifier {
  final SharedPreferences _preferences;
  ThemeMode mode;

  ThemeController(this._preferences)
    : mode =
          ThemeMode.values.asNameMap()[_preferences.getString(kThemeKey)] ??
          ThemeMode.system;

  void choose(ThemeMode value) {
    mode = value;
    _preferences.setString(kThemeKey, value.name);
    notifyListeners();
  }
}
