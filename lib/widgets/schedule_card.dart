import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/schedule.dart';
import '../models/category.dart' as model;

class ScheduleCard extends StatelessWidget {
  final Schedule schedule;
  final model.Category? category;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final bool hasConflict;

  const ScheduleCard({
    super.key,
    required this.schedule,
    this.category,
    required this.onTap,
    required this.onDelete,
    this.hasConflict = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = category == null
        ? const Color(0xFF2563EB)
        : Color(category!.color);

    final now = DateTime.now();

    final isFinished = !schedule.endTime.isAfter(now);

    final isOngoing =
        !schedule.startTime.isAfter(now) && schedule.endTime.isAfter(now);

    final status = isFinished
        ? 'Đã kết thúc'
        : isOngoing
        ? 'Đang diễn ra'
        : 'Sắp diễn ra';

    final statusColor = isFinished
        ? Colors.grey
        : isOngoing
        ? Colors.green
        : Colors.blue;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              schedule.title,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') onTap();
                              if (value == 'delete') onDelete();
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Chỉnh sửa'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(
                                  'Xóa lịch trình',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Icon(Icons.access_time, size: 18, color: color),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${DateFormat('dd/MM HH:mm').format(schedule.startTime.toLocal())}'
                              ' - '
                              '${DateFormat('dd/MM HH:mm').format(schedule.endTime.toLocal())}',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (schedule.description.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          schedule.description,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (schedule.location.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 18,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 6),
                            Expanded(child: Text(schedule.location)),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _tag(status, statusColor),
                          if (category != null) _tag(category!.name, color),
                          if (hasConflict)
                            _tag('Trùng lịch', Colors.orange.shade800),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
