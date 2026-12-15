import 'session_change_notifier.dart';

import '../database/database_helper.dart';
import '../models/schedule.dart';
import '../models/category.dart';

class ScheduleProvider extends SessionChangeNotifier {
  final DatabaseHelper _db;

  ScheduleProvider({DatabaseHelper? database})
    : _db = database ?? DatabaseHelper.instance;

  List<Schedule> _schedules = [];
  List<Category> _categories = [];

  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();

  bool isLoading = false;
  String? errorMessage;

  List<Schedule> get schedules => List.unmodifiable(_schedules);

  List<Category> get categories => List.unmodifiable(_categories);

  DateTime get selectedDay => _selectedDay;

  DateTime get focusedDay => _focusedDay;

  int get totalSchedules => _schedules.length;

  List<Schedule> get selectedDaySchedules => getSchedulesForDay(_selectedDay);

  List<Schedule> get todaySchedules => getSchedulesForDay(DateTime.now());

  int get upcomingSchedules {
    final now = DateTime.now();

    return _schedules
        .where((schedule) => schedule.startTime.isAfter(now))
        .length;
  }

  List<Schedule> getSchedulesForDay(DateTime day) {
    final startOfDay = DateTime(day.year, day.month, day.day);

    final endOfDay = DateTime(day.year, day.month, day.day + 1);

    final result = _schedules.where((schedule) {
      return schedule.startTime.isBefore(endOfDay) &&
          schedule.endTime.isAfter(startOfDay);
    }).toList();

    result.sort((a, b) => a.startTime.compareTo(b.startTime));

    return result;
  }

  void selectDay(DateTime selected, DateTime focused) {
    _selectedDay = selected;
    _focusedDay = focused;
    notifyListeners();
  }

  void changeFocusedDay(DateTime day) {
    _focusedDay = day;
    notifyListeners();
  }

  void goToToday() {
    final now = DateTime.now();

    _selectedDay = now;
    _focusedDay = now;

    notifyListeners();
  }

  Future<void> loadSchedules() async {
    if (isLoading || isDisposed) return;

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final rows = await _db.getAll('schedules', orderBy: 'start_time ASC');

      final categoryRows = await _db.getAll('categories', orderBy: 'id ASC');

      if (isDisposed) return;

      _schedules = rows.map(Schedule.fromMap).toList();

      _categories = categoryRows.map(Category.fromMap).toList();
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  List<Schedule> findConflicts(
    DateTime startTime,
    DateTime endTime, {
    int? excludeId,
  }) {
    return _schedules.where((schedule) {
      if (excludeId != null && schedule.id == excludeId) {
        return false;
      }

      return startTime.isBefore(schedule.endTime) &&
          endTime.isAfter(schedule.startTime);
    }).toList();
  }

  void _validateSchedule(Schedule schedule) {
    if (schedule.title.trim().isEmpty) {
      throw ArgumentError('Schedule title is required');
    }

    if (!schedule.endTime.isAfter(schedule.startTime)) {
      throw ArgumentError('End time must be after start time');
    }
  }

  Future<void> addSchedule(Schedule schedule) async {
    _validateSchedule(schedule);

    await _db.insert('schedules', schedule.toMap());

    await loadSchedules();
  }

  Future<void> updateSchedule(Schedule schedule) async {
    _validateSchedule(schedule);

    if (schedule.id == null) {
      throw ArgumentError('Schedule ID is required');
    }

    await _db.update('schedules', schedule.id!, schedule.toMap());

    await loadSchedules();
  }

  Future<void> deleteSchedule(int id) async {
    await _db.delete('schedules', id);
    await loadSchedules();
  }

  Category? getCategoryById(int? id) {
    if (id == null) return null;

    for (final category in _categories) {
      if (category.id == id) {
        return category;
      }
    }

    return null;
  }
}
