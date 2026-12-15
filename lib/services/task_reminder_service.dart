import '../database/database_helper.dart';
import '../models/reminder.dart';
import '../models/task.dart';
import 'notification_service.dart';
import 'session_log.dart';

class _NotificationFailure implements Exception {}

Future<T> _notify<T>(String step, Future<T> Function() action) async {
  try {
    return await sessionStep('notifications.$step', action);
  } catch (_) {
    throw _NotificationFailure();
  }
}

class TaskReminderService {
  TaskReminderService._() : _db = DatabaseHelper.instance;

  TaskReminderService.forDatabase(DatabaseHelper database) : _db = database;

  static final instance = TaskReminderService._();

  final DatabaseHelper _db;
  final _notifications = NotificationService.instance;

  bool _sessionActive = true;

  static Future<void> _notificationQueue = Future<void>.value();

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _notificationQueue.then((_) => action());

    _notificationQueue = next.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return next;
  }

  int notificationId(int taskId) => taskId * 2 + 1000000;

  Future<int> getReminderMinutes(int taskId) async {
    final taskRow = await _db.getById('tasks', taskId);

    if (taskRow == null) return 0;

    final task = Task.fromMap(taskRow);

    if (task.dueDate == null) return 0;

    final rows = await _db.getAll(
      'reminders',
      where: 'task_id = ?',
      whereArgs: [taskId],
      orderBy: 'id DESC',
    );

    if (rows.isEmpty) return 0;

    final reminder = Reminder.fromMap(rows.first);

    if (!reminder.isEnabled) return 0;

    return task.dueDate!.difference(reminder.remindAt).inMinutes;
  }

  Future<void> saveReminder(int taskId, int minutes) async {
    final taskRow = await _db.getById('tasks', taskId);

    if (taskRow == null) return;

    final task = Task.fromMap(taskRow);

    final db = await _db.database;

    await db.transaction((txn) async {
      await txn.delete('reminders', where: 'task_id = ?', whereArgs: [taskId]);

      if (minutes > 0 && task.dueDate != null) {
        final reminder = Reminder(
          taskId: taskId,
          remindAt: task.dueDate!.subtract(Duration(minutes: minutes)),
        );

        final data = reminder.toMap();
        data.remove('id');

        await txn.insert('reminders', data);
      }
    });

    await refreshReminder(taskId);
  }

  Future<void> refreshReminder(int taskId) {
    return _enqueue(() async {
      if (!_sessionActive) return;
      await _refreshReminder(taskId);
    });
  }

  Future<void> _refreshReminder(int taskId) async {
    await _notify(
      'cancel',
      () => _notifications.cancelNotification(notificationId(taskId)),
    );

    final taskRow = await _db.getById('tasks', taskId);

    if (taskRow == null) return;

    final task = Task.fromMap(taskRow);

    if (task.status == 2 || task.dueDate == null) {
      return;
    }

    if (!task.dueDate!.isAfter(DateTime.now())) {
      return;
    }

    final rows = await _db.getAll(
      'reminders',
      where: 'task_id = ? AND is_enabled = 1',
      whereArgs: [taskId],
    );

    if (rows.isEmpty) return;

    final reminder = Reminder.fromMap(rows.first);

    if (!await _notify('permission', _notifications.notificationsEnabled)) {
      throw _NotificationFailure();
    }

    final now = DateTime.now();

    final remindAt = reminder.remindAt.isAfter(now)
        ? reminder.remindAt
        : now.add(const Duration(seconds: 2));

    await _notify(
      'schedule',
      () => _notifications.scheduleNotification(
        id: notificationId(taskId),
        title: 'Công việc sắp đến hạn',
        body: 'Đừng quên hoàn thành: ${task.title}',
        scheduledTime: remindAt,
        payload: 'task:$taskId',
      ),
    );
  }

  // Khoi phuc nhac nho cua tai khoan hien tai.
  Future<void> initializeSession() async {
    var cleared = false;
    try {
      await cancelSessionNotifications();
      cleared = true;
    } on _NotificationFailure {
      sessionLog('notifications disabled pending cleanup');
    }
    await sessionStep('sqlite.open', () => _db.database);
    if (cleared && !_disposed) await restoreReminders();
  }

  bool _disposed = false;

  Future<void> endSession() async {
    _disposed = true;
    try {
      await cancelSessionNotifications();
    } on _NotificationFailure {
      sessionLog('notifications cleanup failed on dispose');
    }
  }

  Future<void> restoreReminders() async {
    if (_disposed) return;
    try {
      await sessionStep('reminders.restore', _restore);
    } on _NotificationFailure {
      sessionLog('notifications unavailable');
    }
  }

  Future<void> _restore() async {
    _sessionActive = true;
    if (!await _notify('permission', _notifications.notificationsEnabled)) {
      return;
    }

    final rows = await _db.getAll(
      'reminders',
      where: 'task_id IS NOT NULL AND is_enabled = 1',
    );

    final taskIds = rows.map((row) => row['task_id'] as int).toSet();

    for (final taskId in taskIds) {
      await refreshReminder(taskId);
    }
  }

  // Huy thong bao khi ket thuc phien dang nhap.
  // Khong xoa du lieu reminders trong SQLite.
  Future<void> cancelSessionNotifications() {
    _sessionActive = false;

    return _enqueue(() async {
      await _notify('clear', _notifications.cancelAllNotifications);
    });
  }

  Future<void> cancelReminder(int taskId) {
    return _enqueue(() async {
      if (!_sessionActive) return;

      await _notify(
        'cancel',
        () => _notifications.cancelNotification(notificationId(taskId)),
      );
    });
  }
}
