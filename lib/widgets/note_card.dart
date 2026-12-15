import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/note.dart';
import '../constants/note_options.dart';
import '../models/category.dart' as model;

class NoteCard extends StatelessWidget {
  final Note note;
  final model.Category? category;
  final VoidCallback onTap;
  final VoidCallback onPin;
  final VoidCallback onDelete;

  const NoteCard({
    super.key,
    required this.note,
    this.category,
    required this.onTap,
    required this.onPin,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final color = category == null
        ? const Color(0xFF2563EB)
        : Color(category!.color);

    final background = note.color == Note.defaultColor
        ? Theme.of(context).colorScheme.surface
        : Color(note.color);

    final foreground = note.color == Note.defaultColor
        ? Theme.of(context).colorScheme.onSurface
        : const Color(0xFF1E293B);

    final priorityColor = Color(NoteOptions.priorityColor(note.priority));

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withValues(alpha: 0.25)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      note.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (note.isPinned)
                    Icon(Icons.push_pin, color: color, size: 20),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') onTap();
                      if (value == 'pin') onPin();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Chỉnh sửa'),
                      ),
                      PopupMenuItem(
                        value: 'pin',
                        child: Text(note.isPinned ? 'Bỏ ghim' : 'Ghim ghi chú'),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Xóa ghi chú',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (note.imagePath != null) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(note.imagePath!),
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) {
                      return const SizedBox(
                        height: 70,
                        child: Center(child: Text('Không thể tải hình ảnh')),
                      );
                    },
                  ),
                ),
              ],
              if (note.content.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  note.content,
                  style: TextStyle(color: foreground),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: priorityColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Ưu tiên: ${NoteOptions.priorityLabel(note.priority)}',
                      style: TextStyle(
                        color: priorityColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (category != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        category!.name,
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  Text(
                    DateFormat('dd/MM/yyyy HH:mm')
                        .format(note.updatedAt.toLocal()),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
