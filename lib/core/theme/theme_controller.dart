import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light/dark choice. Follows the device until the user taps the toggle,
/// then the choice is remembered on this device.
class ThemeController extends ChangeNotifier {
  static const _key = 'theme_mode';

  ThemeMode mode = ThemeMode.system;

  Future<void> load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      mode = ThemeMode.values.asNameMap()[saved] ?? ThemeMode.system;
      notifyListeners();
    } catch (_) {
      // Storage unavailable (e.g. tests): keep following the device.
    }
  }

  Future<void> setMode(ThemeMode value) async {
    mode = value;
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setString(_key, value.name);
    } catch (_) {}
  }
}
