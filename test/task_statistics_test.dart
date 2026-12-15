import 'package:flutter_test/flutter_test.dart';
import 'package:smart_planner/models/task_statistics.dart';

void main() {
  group('TaskStatistics', () {
    test('Empty tasks return zero percent', () {
      const stats = TaskStatistics(
        totalTasks: 0,
        completedTasks: 0,
        overdueTasks: 0,
      );

      expect(stats.completionRate, 0);
      expect(stats.percentage, 0);
    });

    test('Half completed returns 50 percent', () {
      const stats = TaskStatistics(
        totalTasks: 4,
        completedTasks: 2,
        overdueTasks: 1,
      );

      expect(stats.completionRate, 0.5);
      expect(stats.percentage, 50);
    });

    test('All completed returns 100 percent', () {
      const stats = TaskStatistics(
        totalTasks: 4,
        completedTasks: 4,
        overdueTasks: 0,
      );

      expect(stats.percentage, 100);
    });

    test('Firebase statistics are parsed correctly', () {
      final stats = TaskStatistics.fromValue({
        'totalTasks': 4,
        'completedTasks': 3,
        'overdueTasks': 1,
      });

      expect(stats, isNotNull);
      expect(stats!.percentage, 75);
    });

    test('Invalid statistics are rejected', () {
      final stats = TaskStatistics.fromValue({
        'totalTasks': 2,
        'completedTasks': 5,
        'overdueTasks': 0,
      });

      expect(stats, isNull);
    });

    test('Missing Firebase data is handled safely', () {
      expect(TaskStatistics.fromValue(null), isNull);
    });
  });
}
