class Reminder {
  final int? id;
  final int? taskId;
  final int? scheduleId;
  final DateTime remindAt;
  final bool isEnabled;

  const Reminder({
    this.id,
    this.taskId,
    this.scheduleId,
    required this.remindAt,
    this.isEnabled = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'task_id': taskId,
      'schedule_id': scheduleId,
      'remind_at': remindAt.toIso8601String(),
      'is_enabled': isEnabled ? 1 : 0,
    };
  }

  factory Reminder.fromMap(Map<String, dynamic> map) {
    return Reminder(
      id: map['id'] as int?,
      taskId: map['task_id'] as int?,
      scheduleId: map['schedule_id'] as int?,
      remindAt: DateTime.parse(map['remind_at'] as String),
      isEnabled: map['is_enabled'] == 1,
    );
  }
}
