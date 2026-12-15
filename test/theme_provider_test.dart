import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_planner/providers/theme_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Default theme is light', () async {
    final provider = ThemeProvider();

    await provider.loadTheme();

    expect(provider.isDarkMode, false);

    provider.dispose();
  });

  test('Dark mode can be enabled', () async {
    final provider = ThemeProvider();

    await provider.setDarkMode(true);

    expect(provider.isDarkMode, true);

    provider.dispose();
  });

  test('Dark mode is saved and restored', () async {
    final first = ThemeProvider();

    await first.setDarkMode(true);

    final second = ThemeProvider();

    await second.loadTheme();

    expect(second.isDarkMode, true);

    first.dispose();
    second.dispose();
  });

  test('Theme can return to light mode', () async {
    final provider = ThemeProvider();

    await provider.setDarkMode(true);
    await provider.setDarkMode(false);

    expect(provider.isDarkMode, false);

    provider.dispose();
  });
}
