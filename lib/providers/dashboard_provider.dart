import 'session_change_notifier.dart';

import '../database/database_helper.dart';
import '../models/task.dart';

class DashboardProvider extends SessionChangeNotifier {
  final DatabaseHelper _db;

  DashboardProvider({DatabaseHelper? database})
    : _db = database ?? DatabaseHelper.instance;

  int totalNotes = 0;
  int totalTasks = 0;
  int totalSchedules = 0;
  int completedTasks = 0;

  bool isLoading = false;
  String? errorMessage;

  List<Task> todayTasks = [];

  double get completionRate {
    if (totalTasks == 0) return 0;
    return completedTasks / totalTasks;
  }

  Future<void> loadDashboard() async {
    if (isLoading || isDisposed) return;

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final notes = await _db.getAll('notes');
      final tasks = await _db.getAll('tasks');
      final schedules = await _db.getAll('schedules');

      if (isDisposed) return;

      totalNotes = notes.length;
      totalTasks = tasks.length;
      totalSchedules = schedules.length;

      completedTasks = tasks.where((task) => task['status'] == 2).length;

      final now = DateTime.now();

      todayTasks = tasks.map((item) => Task.fromMap(item)).where((task) {
        final date = task.dueDate?.toLocal();

        if (date == null) return false;

        return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      }).toList();

      todayTasks.sort((a, b) => b.priority.compareTo(a.priority));
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
