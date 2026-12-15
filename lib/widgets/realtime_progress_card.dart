import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/task_statistics.dart';
import '../services/realtime_database_service.dart';

class RealtimeProgressCard extends StatefulWidget {
  final int totalTasks;
  final int completedTasks;

  const RealtimeProgressCard({
    super.key,
    required this.totalTasks,
    required this.completedTasks,
  });

  @override
  State<RealtimeProgressCard> createState() => _RealtimeProgressCardState();
}

class _RealtimeProgressCardState extends State<RealtimeProgressCard> {
  Stream<TaskStatistics?>? _statisticsStream;
  Stream<bool>? _connectionStream;

  @override
  void initState() {
    super.initState();

    if (Firebase.apps.isEmpty) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) return;

    final service = RealtimeDatabaseService.instance;

    _statisticsStream = service.watchTaskStatistics(uid);
    _connectionStream = service.watchConnection();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _connectionStream,
      initialData: false,
      builder: (context, connectionSnapshot) {
        return StreamBuilder<TaskStatistics?>(
          stream: _statisticsStream,
          builder: (context, statisticsSnapshot) {
            final remote = statisticsSnapshot.data;

            final connected =
                connectionSnapshot.data == true && !connectionSnapshot.hasError;

            final useFirebase =
                connected &&
                !statisticsSnapshot.hasError &&
                remote != null &&
                remote.totalTasks == widget.totalTasks &&
                remote.completedTasks == widget.completedTasks;

            final statistics = useFirebase
                ? remote
                : TaskStatistics(
                    totalTasks: widget.totalTasks,
                    completedTasks: widget.completedTasks,
                    overdueTasks: 0,
                  );

            final status = useFirebase
                ? 'Realtime'
                : connected
                ? 'Dữ liệu cục bộ'
                : 'Offline';

            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Tiến độ công việc',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              useFirebase
                                  ? Icons.cloud_done_outlined
                                  : connected
                                  ? Icons.storage
                                  : Icons.cloud_off,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              status,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${statistics.percentage}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: statistics.completionRate,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(10),
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${statistics.completedTasks}/'
                    '${statistics.totalTasks} công việc hoàn thành',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
