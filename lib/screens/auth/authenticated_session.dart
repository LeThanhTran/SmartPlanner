import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../../database/database_helper.dart';

import '../../providers/dashboard_provider.dart';
import '../../providers/note_provider.dart';
import '../../providers/task_provider.dart';
import '../../providers/schedule_provider.dart';

import '../../services/auth_service.dart';
import '../../services/task_reminder_service.dart';

import '../main_screen.dart';

class AuthenticatedSession extends StatefulWidget {
  final User user;

  const AuthenticatedSession({super.key, required this.user});

  @override
  State<AuthenticatedSession> createState() => _AuthenticatedSessionState();
}

class _AuthenticatedSessionState extends State<AuthenticatedSession> {
  late final DatabaseHelper _database;
  late final TaskReminderService _reminders;

  late Future<void> _initialization;

  bool _loggingOut = false;

  @override
  void initState() {
    super.initState();

    _database = DatabaseHelper.forUser(widget.user.uid);

    _reminders = TaskReminderService.forDatabase(_database);

    _initialization = _initializeSession();
  }

  Future<void> _initializeSession() => _reminders.initializeSession();

  @override
  void dispose() {
    unawaited(_reminders.endSession());
    super.dispose();
  }

  Future<void> _logout() async {
    if (_loggingOut) return;

    setState(() {
      _loggingOut = true;
    });

    var cleared = false;
    try {
      await _reminders.cancelSessionNotifications();
      cleared = true;

      await AuthService.instance.logout();

      debugPrint('LOGOUT SUCCESSFULLY');
    } catch (error) {
      if (cleared && AuthService.instance.currentUser?.uid == widget.user.uid) {
        try {
          await _reminders.restoreReminders();
        } catch (restoreError) {
          debugPrint('RESTORE REMINDERS WARNING: $restoreError');
        }
      }

      if (!mounted) return;

      setState(() {
        _loggingOut = false;
      });

      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 56,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Không thể khởi tạo dữ liệu tài khoản.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () {
                          setState(() {
                            _initialization = _initializeSession();
                          });
                        },
                        child: const Text('Thử lại'),
                      ),
                      TextButton(
                        onPressed: _loggingOut
                            ? null
                            : () async {
                                try {
                                  await _logout();
                                } catch (_) {
                                  if (!context.mounted) return;

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Không thể đăng xuất.'),
                                    ),
                                  );
                                }
                              },
                        child: const Text('Đăng xuất'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Đang tải dữ liệu cá nhân...'),
                ],
              ),
            ),
          );
        }

        return AbsorbPointer(
          absorbing: _loggingOut,
          child: MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) =>
                    DashboardProvider(database: _database)..loadDashboard(),
              ),
              ChangeNotifierProvider(
                create: (_) => NoteProvider(database: _database)..loadNotes(),
              ),
              ChangeNotifierProvider(
                create: (_) =>
                    TaskProvider(database: _database, reminders: _reminders)
                      ..loadTasks(),
              ),
              ChangeNotifierProvider(
                create: (_) =>
                    ScheduleProvider(database: _database)..loadSchedules(),
              ),
            ],
            child: Navigator(
              onGenerateRoute: (settings) {
                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => MainScreen(
                    accountEmail: widget.user.email ?? 'Tài khoản Firebase',
                    onLogout: _logout,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
