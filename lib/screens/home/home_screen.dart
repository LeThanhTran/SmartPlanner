import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../providers/dashboard_provider.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/realtime_progress_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String getToday() {
    final now = DateTime.now();

    const weekdays = [
      'Thứ Hai',
      'Thứ Ba',
      'Thứ Tư',
      'Thứ Năm',
      'Thứ Sáu',
      'Thứ Bảy',
      'Chủ Nhật',
    ];

    return '${weekdays[now.weekday - 1]}, '
        '${DateFormat('dd/MM/yyyy').format(now)}';
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();

    if (dashboard.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (dashboard.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            const Text('Không thể tải dữ liệu'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: dashboard.loadDashboard,
              child: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: dashboard.loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Xin chào!',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            getToday(),
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          const Text('Hãy lên kế hoạch cho ngày của bạn.'),
          const SizedBox(height: 24),

          RealtimeProgressCard(
            totalTasks: dashboard.totalTasks,
            completedTasks: dashboard.completedTasks,
          ),

          const SizedBox(height: 24),
          const Text(
            'Tổng quan',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),

          OrientationBuilder(
            builder: (context, orientation) {
              final isLandscape =
                  MediaQuery.of(context).orientation == Orientation.landscape;

              return GridView.count(
                crossAxisCount: isLandscape ? 3 : 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 160,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  StatCard(
                    title: 'Ghi chú',
                    value: dashboard.totalNotes,
                    icon: Icons.note_alt_outlined,
                    color: const Color(0xFF2563EB),
                  ),
                  StatCard(
                    title: 'Công việc',
                    value: dashboard.totalTasks,
                    icon: Icons.checklist,
                    color: const Color(0xFFEA580C),
                  ),
                  StatCard(
                    title: 'Lịch trình',
                    value: dashboard.totalSchedules,
                    icon: Icons.calendar_month,
                    color: const Color(0xFF9333EA),
                  ),
                  StatCard(
                    title: 'Hoàn thành',
                    value: dashboard.completedTasks,
                    icon: Icons.check_circle_outline,
                    color: const Color(0xFF16A34A),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 24),
          const Text(
            'Công việc hôm nay',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),

          if (dashboard.todayTasks.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      size: 52,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Chưa có công việc nào đến hạn hôm nay',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ...dashboard.todayTasks.map(
              (task) => Card(
                child: ListTile(
                  leading: Icon(
                    task.status == 2
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: task.status == 2 ? Colors.green : Colors.grey,
                  ),
                  title: Text(task.title),
                  subtitle: Text(
                    task.status == 2 ? 'Đã hoàn thành' : 'Chưa hoàn thành',
                  ),
                  trailing: Text(
                    DateFormat('HH:mm').format(task.dueDate!.toLocal()),
                  ),
                ),
              ),
            ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
