import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/task.dart';
import '../../providers/task_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../widgets/task_card.dart';
import 'task_editor_screen.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  Future<void> _openEditor(BuildContext context, {Task? task}) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => TaskEditorScreen(task: task)));
  }

  Future<void> _performAction(
    BuildContext context,
    Future<void> Function() action,
    String message,
  ) async {
    final dashboard = context.read<DashboardProvider>();

    try {
      await action();
      await dashboard.loadDashboard();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Có lỗi xảy ra: $error')));
    }
  }

  Future<void> _deleteTask(BuildContext context, Task task) async {
    final provider = context.read<TaskProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa công việc'),
        content: Text('Bạn có chắc muốn xóa "${task.title}" không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed != true || task.id == null || !context.mounted) {
      return;
    }

    await _performAction(
      context,
      () => provider.deleteTask(task.id!),
      'Đã xóa công việc',
    );
  }

  Widget _stat(BuildContext context, String title, int value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: 'add_task',
        tooltip: 'Thêm công việc',
        onPressed: provider.isLoading || provider.errorMessage != null
            ? null
            : () => _openEditor(context),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await provider.loadTasks();

            if (context.mounted) {
              await context.read<DashboardProvider>().loadDashboard();
            }
          },
          child: ListView(
            padding: EdgeInsets.zero,
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                child: Row(
                  children: [
                    _stat(context, 'Tổng số', provider.totalTasks, Colors.blue),
                    const SizedBox(width: 8),
                    _stat(
                      context,
                      'Hoàn thành',
                      provider.completedTasks,
                      Colors.green,
                    ),
                    const SizedBox(width: 8),
                    _stat(
                      context,
                      'Quá hạn',
                      provider.overdueTasks,
                      Colors.red,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  onChanged: provider.searchTasks,
                  decoration: const InputDecoration(
                    hintText: 'Tìm kiếm công việc...',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 12,
                    ),
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    _filterChip(
                      'Tất cả',
                      provider.selectedStatus == null && !provider.overdueOnly,
                      () => provider.filterByStatus(null),
                    ),
                    _filterChip(
                      'Chưa làm',
                      provider.selectedStatus == 0,
                      () => provider.filterByStatus(0),
                    ),
                    _filterChip(
                      'Đang làm',
                      provider.selectedStatus == 1,
                      () => provider.filterByStatus(1),
                    ),
                    _filterChip(
                      'Hoàn thành',
                      provider.selectedStatus == 2,
                      () => provider.filterByStatus(2),
                    ),
                    _filterChip(
                      'Quá hạn',
                      provider.overdueOnly,
                      () => provider.filterOverdue(!provider.overdueOnly),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    _filterChip(
                      'Mọi danh mục',
                      provider.selectedCategoryId == null,
                      () => provider.filterByCategory(null),
                    ),
                    ...provider.categories.map(
                      (category) => _filterChip(
                        category.name,
                        provider.selectedCategoryId == category.id,
                        () => provider.filterByCategory(
                          provider.selectedCategoryId == category.id
                              ? null
                              : category.id,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _buildContent(context, provider),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }

  Widget _buildContent(BuildContext context, TaskProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Không thể tải công việc'),
            const SizedBox(height: 4),
            FilledButton(
              onPressed: provider.loadTasks,
              child: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }

    final tasks = provider.tasks;

    if (tasks.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.assignment_outlined,
                size: 40,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 6),
              Text(
                provider.totalTasks == 0
                    ? 'Chưa có công việc nào'
                    : 'Không tìm thấy công việc phù hợp',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      primary: false,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 80),
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];

        return TaskCard(
          task: task,
          category: provider.getCategoryById(task.categoryId),
          isOverdue: provider.isOverdue(task),
          onTap: () => _openEditor(context, task: task),
          onToggle: () => _performAction(
            context,
            () => provider.toggleCompleted(task),
            task.status == 2
                ? 'Đã mở lại công việc'
                : 'Đã hoàn thành công việc',
          ),
          onStatusChanged: (status) => _performAction(
            context,
            () => provider.changeStatus(task, status),
            'Đã cập nhật trạng thái',
          ),
          onDelete: () => _deleteTask(context, task),
        );
      },
    );
  }
}
