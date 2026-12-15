import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../models/category.dart' as model;

class TaskCard extends StatelessWidget {
  final Task task;
  final model.Category? category;
  final bool isOverdue;

  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final ValueChanged<int> onStatusChanged;

  const TaskCard({
    super.key,
    required this.task,
    this.category,
    required this.isOverdue,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
    required this.onStatusChanged,
  });

  static const priorities = ['Thấp', 'Trung bình', 'Cao', 'Khẩn cấp'];

  static const priorityColors = [
    Color(0xFF16A34A),
    Color(0xFFA16207),
    Color(0xFFEA580C),
    Color(0xFFDC2626),
  ];

  static const statuses = ['Chưa thực hiện', 'Đang thực hiện', 'Đã hoàn thành'];

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final completed = task.status == 2;
    final priorityColor = priorityColors[task.priority];

    final statusColor = completed
        ? Colors.green
        : task.status == 1
        ? Colors.blue
        : Colors.grey;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isOverdue
              ? Colors.red.shade200
              : priorityColor.withValues(alpha: 0.2),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    tooltip: completed
                        ? 'Đánh dấu chưa hoàn thành'
                        : 'Đánh dấu hoàn thành',
                    onPressed: onToggle,
                    icon: Icon(
                      completed
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: completed ? Colors.green : Colors.grey,
                      size: 27,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 9),
                      child: Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          decoration: completed
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      switch (value) {
                        case 'edit':
                          onTap();
                          break;
                        case 'pending':
                          onStatusChanged(0);
                          break;
                        case 'progress':
                          onStatusChanged(1);
                          break;
                        case 'completed':
                          onStatusChanged(2);
                          break;
                        case 'delete':
                          onDelete();
                          break;
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                      PopupMenuItem(
                        value: 'pending',
                        child: Text('Chưa thực hiện'),
                      ),
                      PopupMenuItem(
                        value: 'progress',
                        child: Text('Đang thực hiện'),
                      ),
                      PopupMenuItem(
                        value: 'completed',
                        child: Text('Đã hoàn thành'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Xóa công việc',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (task.description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 48, bottom: 12),
                  child: Text(
                    task.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              if (task.dueDate != null)
                Padding(
                  padding: const EdgeInsets.only(left: 10, bottom: 12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: isOverdue ? Colors.red : Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          DateFormat('dd/MM/yyyy HH:mm')
                              .format(task.dueDate!.toLocal()),
                          style: TextStyle(
                            color: isOverdue ? Colors.red : Colors.grey,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _tag(priorities[task.priority], priorityColor),
                  _tag(statuses[task.status], statusColor),
                  if (category != null)
                    _tag(category!.name, Color(category!.color)),
                  if (isOverdue) _tag('Quá hạn', Colors.red),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
