import '../models/task_statistics.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class RealtimeDatabaseService {
  RealtimeDatabaseService._();

  static final RealtimeDatabaseService instance = RealtimeDatabaseService._();

  static const String databaseUrl =
      'https://smart-planner-839d0-default-rtdb.asia-southeast1.firebasedatabase.app';

  FirebaseDatabase get _database => FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: databaseUrl,
  );

  DatabaseReference _statisticsRef(String uid) {
    if (FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('Tai khoan khong hop le');
    }

    return _database.ref('users/$uid/statistics');
  }

  Future<void> saveStatistics({
    required String uid,
    required int totalTasks,
    required int completedTasks,
    required int overdueTasks,
  }) async {
    final completionRate = totalTasks == 0
        ? 0.0
        : completedTasks / totalTasks * 100;

    await _statisticsRef(uid).set({
      'totalTasks': totalTasks,
      'completedTasks': completedTasks,
      'overdueTasks': overdueTasks,
      'completionRate': completionRate,
      'updatedAt': ServerValue.timestamp,
    });
  }

  Stream<DatabaseEvent> watchStatistics(String uid) {
    return _statisticsRef(uid).onValue;
  }

  Stream<TaskStatistics?> watchTaskStatistics(String uid) async* {
    await for (final event in watchStatistics(uid)) {
      if (FirebaseAuth.instance.currentUser?.uid != uid) {
        return;
      }

      yield TaskStatistics.fromValue(event.snapshot.value);
    }
  }

  Stream<bool> watchConnection() async* {
    await for (final event in _database.ref('.info/connected').onValue) {
      yield event.snapshot.value == true;
    }
  }

  Future<DataSnapshot> getStatistics(String uid) {
    return _statisticsRef(uid).get();
  }
}
