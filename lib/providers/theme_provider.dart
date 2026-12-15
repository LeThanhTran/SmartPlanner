import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _themeKey = 'smart_planner_dark_mode';

  bool _isDarkMode = false;

  bool get isDarkMode => _isDarkMode;

  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  Future<void> loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      _isDarkMode = prefs.getBool(_themeKey) ?? false;
      debugPrint('THEME LOADED: $_isDarkMode');

      notifyListeners();
    } catch (error) {
      debugPrint('LOAD THEME WARNING: $error');
    }
  }

  Future<void> setDarkMode(bool value) async {
    if (_isDarkMode == value) return;

    _isDarkMode = value;

    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();

      final saved = await prefs.setBool(_themeKey, value);
      debugPrint('THEME SAVED: $value - SUCCESS: $saved');
    } catch (error) {
      debugPrint('SAVE THEME WARNING: $error');
    }
  }

  Future<void> toggleTheme() async {
    await setDarkMode(!_isDarkMode);
  }
}
