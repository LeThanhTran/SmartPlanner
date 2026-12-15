import 'dart:io';

import 'package:material_ui/material_ui.dart';

class NoteImageAttachment extends StatelessWidget {
  final String? imagePath;
  final bool isLoading;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  const NoteImageAttachment({
    super.key,
    required this.imagePath,
    required this.onPick,
    required this.onRemove,
    this.isLoading = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final path = imagePath;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (path != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              File(path),
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) {
                return const SizedBox(
                  height: 120,
                  child: Center(child: Text('Không thể tải hình ảnh')),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
        OutlinedButton.icon(
          onPressed: enabled && !isLoading ? onPick : null,
          icon: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.image_outlined),
          label: Text(
            isLoading
                ? 'Đang tải ảnh...'
                : path == null
                ? 'Thêm hình ảnh'
                : 'Thay đổi hình ảnh',
          ),
        ),
        if (path != null)
          TextButton.icon(
            onPressed: enabled && !isLoading ? onRemove : null,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Bỏ hình ảnh'),
          ),
      ],
    );
  }
}
