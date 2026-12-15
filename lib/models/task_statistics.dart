class TaskStatistics {
  final int totalTasks;
  final int completedTasks;
  final int overdueTasks;

  const TaskStatistics({
    required this.totalTasks,
    required this.completedTasks,
    required this.overdueTasks,
  });

  double get completionRate {
    if (totalTasks <= 0) return 0;

    return (completedTasks / totalTasks).clamp(0.0, 1.0).toDouble();
  }

  int get percentage => (completionRate * 100).round();

  static TaskStatistics? fromValue(Object? value) {
    if (value is! Map) return null;

    final total = value['totalTasks'];
    final completed = value['completedTasks'];
    final overdue = value['overdueTasks'];

    if (total is! int || completed is! int || overdue is! int) {
      return null;
    }

    if (total < 0 ||
        completed < 0 ||
        completed > total ||
        overdue < 0 ||
        overdue > total - completed) {
      return null;
    }

    return TaskStatistics(
      totalTasks: total,
      completedTasks: completed,
      overdueTasks: overdue,
    );
  }
}
