import 'package:flutter/foundation.dart' show debugPrint;

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../services/realtime_database_service.dart';

import 'session_change_notifier.dart';

import '../database/database_helper.dart';
import '../models/task.dart';
import '../models/category.dart';
import '../services/task_reminder_service.dart';

class TaskProvider extends SessionChangeNotifier {
  final DatabaseHelper _db;
  final String? _uid;

  TaskProvider({DatabaseHelper? database, TaskReminderService? reminders})
    : _uid = database == null ? null : FirebaseAuth.instance.currentUser?.uid,
      _db = database ?? DatabaseHelper.instance,
      _reminders =
          reminders ??
          (database == null
              ? TaskReminderService.instance
              : TaskReminderService.forDatabase(database));

  List<Task> _tasks = [];
  List<Category> _categories = [];

  String _searchQuery = '';
  int? _selectedStatus;
  int? _selectedCategoryId;
  bool _overdueOnly = false;

  bool isLoading = false;
  String? errorMessage;

  List<Category> get categories => List.unmodifiable(_categories);

  String get searchQuery => _searchQuery;

  int? get selectedStatus => _selectedStatus;

  int? get selectedCategoryId => _selectedCategoryId;

  bool get overdueOnly => _overdueOnly;

  int get totalTasks => _tasks.length;

  int get pendingTasks => _tasks.where((task) => task.status == 0).length;

  int get inProgressTasks => _tasks.where((task) => task.status == 1).length;

  int get completedTasks => _tasks.where((task) => task.status == 2).length;

  int get overdueTasks => _tasks.where(isOverdue).length;

  double get completionRate {
    if (_tasks.isEmpty) return 0;

    return completedTasks / totalTasks;
  }

  bool isOverdue(Task task) {
    return task.status != 2 &&
        task.dueDate != null &&
        task.dueDate!.isBefore(DateTime.now());
  }

  List<Task> get tasks {
    final query = _searchQuery.trim().toLowerCase();

    final result = _tasks.where((task) {
      final matchesSearch =
          task.title.toLowerCase().contains(query) ||
          task.description.toLowerCase().contains(query);

      final matchesStatus =
          _selectedStatus == null || task.status == _selectedStatus;

      final matchesCategory =
          _selectedCategoryId == null || task.categoryId == _selectedCategoryId;

      final matchesOverdue = !_overdueOnly || isOverdue(task);

      return matchesSearch &&
          matchesStatus &&
          matchesCategory &&
          matchesOverdue;
    }).toList();

    result.sort((a, b) {
      final aCompleted = a.status == 2 ? 1 : 0;
      final bCompleted = b.status == 2 ? 1 : 0;

      final completedCompare = aCompleted.compareTo(bCompleted);

      if (completedCompare != 0) {
        return completedCompare;
      }

      final aOverdue = isOverdue(a) ? 0 : 1;
      final bOverdue = isOverdue(b) ? 0 : 1;

      final overdueCompare = aOverdue.compareTo(bOverdue);

      if (overdueCompare != 0) {
        return overdueCompare;
      }

      final priorityCompare = b.priority.compareTo(a.priority);

      if (priorityCompare != 0) {
        return priorityCompare;
      }

      if (a.dueDate == null && b.dueDate != null) {
        return 1;
      }

      if (a.dueDate != null && b.dueDate == null) {
        return -1;
      }

      if (a.dueDate != null && b.dueDate != null) {
        final dateCompare = a.dueDate!.compareTo(b.dueDate!);

        if (dateCompare != 0) {
          return dateCompare;
        }
      }

      return b.createdAt.compareTo(a.createdAt);
    });

    return result;
  }

  Future<void> _syncStatistics() async {
    final uid = _uid;

    if (uid == null || isDisposed) return;

    try {
      if (FirebaseAuth.instance.currentUser?.uid != uid) {
        return;
      }

      await RealtimeDatabaseService.instance.saveStatistics(
        uid: uid,
        totalTasks: totalTasks,
        completedTasks: completedTasks,
        overdueTasks: overdueTasks,
      );
    } catch (error) {
      // Firebase errors must not interrupt local SQLite operations.
      debugPrint('STATISTICS SYNC WARNING: $error');
    }
  }

  Future<void> loadTasks() async {
    if (isLoading || isDisposed) return;

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final rows = await _db.getAll('tasks');

      final categoryRows = await _db.getAll('categories', orderBy: 'id ASC');

      if (isDisposed) return;

      _tasks = rows.map(Task.fromMap).toList();

      _categories = categoryRows.map(Category.fromMap).toList();

      unawaited(_syncStatistics());
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void searchTasks(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void filterByStatus(int? status) {
    _selectedStatus = status;
    _overdueOnly = false;
    notifyListeners();
  }

  void filterByCategory(int? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void filterOverdue(bool value) {
    _overdueOnly = value;

    if (value) {
      _selectedStatus = null;
    }

    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedStatus = null;
    _selectedCategoryId = null;
    _overdueOnly = false;
    notifyListeners();
  }

  String? reminderWarning;

  final TaskReminderService _reminders;

  Future<int> getReminderMinutes(int taskId) {
    return _reminders.getReminderMinutes(taskId);
  }

  Future<void> _handleReminder(Future<void> Function() action) async {
    reminderWarning = null;

    try {
      await action();
    } catch (error) {
      reminderWarning =
          'Đã lưu thay đổi nhưng không thể cập nhật thông báo: $error';
    }
  }

  Future<void> addTask(Task task, {int reminderMinutes = 0}) async {
    final id = await _db.insert('tasks', task.toMap());

    await _handleReminder(() => _reminders.saveReminder(id, reminderMinutes));

    await loadTasks();
  }

  Future<void> updateTask(Task task, {int? reminderMinutes}) async {
    if (task.id == null) {
      throw ArgumentError('Task ID is required');
    }

    final minutes =
        reminderMinutes ?? await _reminders.getReminderMinutes(task.id!);

    await _db.update('tasks', task.id!, task.toMap());

    await _handleReminder(() => _reminders.saveReminder(task.id!, minutes));

    await loadTasks();
  }

  Future<void> deleteTask(int id) async {
    await _handleReminder(() => _reminders.cancelReminder(id));

    await _db.delete('tasks', id);
    await loadTasks();
  }

  Future<void> changeStatus(Task task, int status) async {
    if (task.id == null) {
      throw ArgumentError('Task ID is required');
    }

    if (status < 0 || status > 2) {
      throw ArgumentError('Invalid task status');
    }

    await _db.update('tasks', task.id!, {'status': status});

    await _handleReminder(() => _reminders.refreshReminder(task.id!));

    await loadTasks();
  }

  Future<void> toggleCompleted(Task task) async {
    await changeStatus(task, task.status == 2 ? 0 : 2);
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
