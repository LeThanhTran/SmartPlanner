import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/auth_gate.dart';
import 'screens/auth/authenticated_session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final themeProvider = ThemeProvider();

  await themeProvider.loadTheme();

  debugPrint('FIREBASE INITIALIZED SUCCESSFULLY');

  runApp(
    ChangeNotifierProvider.value(value: themeProvider, child: const MyApp()),
  );
}

class MyApp extends StatelessWidget {
  final Widget? home;

  const MyApp({super.key, this.home});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider?>();

    return MaterialApp(
      title: 'Smart Planner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeProvider?.themeMode ?? ThemeMode.light,
      home:
          home ??
          AuthGate(
            authenticatedBuilder: (user) {
              return AuthenticatedSession(key: ValueKey(user.uid), user: user);
            },
          ),
    );
  }
}
