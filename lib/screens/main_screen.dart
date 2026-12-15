import 'package:material_ui/material_ui.dart';

import 'home/home_screen.dart';
import 'notes/notes_screen.dart';
import 'tasks/tasks_screen.dart';
import 'schedule/schedule_screen.dart';
import 'settings/settings_screen.dart';

class MainScreen extends StatefulWidget {
  final String? accountEmail;
  final Future<void> Function()? onLogout;

  const MainScreen({super.key, this.accountEmail, this.onLogout});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  late final List<Widget> _screens;

  final List<String> _titles = const [
    'Smart Planner',
    'Ghi chú',
    'Công việc',
    'Lịch trình',
    'Cài đặt',
  ];

  @override
  void initState() {
    super.initState();

    _screens = [
      const HomeScreen(),
      const NotesScreen(),
      const TasksScreen(),
      const ScheduleScreen(),
      SettingsScreen(
        accountEmail: widget.accountEmail,
        onLogout: widget.onLogout,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      body: IndexedStack(index: _selectedIndex, children: _screens),

      bottomNavigationBar: NavigationBar(
        height: 64,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Trang chủ',
          ),

          NavigationDestination(
            icon: Icon(Icons.note_alt_outlined),
            selectedIcon: Icon(Icons.note_alt),
            label: 'Ghi chú',
          ),

          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Công việc',
          ),

          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Lịch',
          ),

          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Cài đặt',
          ),
        ],
      ),
    );
  }
}
