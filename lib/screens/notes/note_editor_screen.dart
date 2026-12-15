import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/note.dart';
import '../../services/note_image_service.dart';
import '../../widgets/note_image_attachment.dart';
import '../../widgets/note_color_picker.dart';
import '../../widgets/note_priority_picker.dart';
import '../../providers/note_provider.dart';
import '../../providers/dashboard_provider.dart';

class NoteEditorScreen extends StatefulWidget {
  final Note? note;

  const NoteEditorScreen({super.key, this.note});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _contentController;

  int? _categoryId;
  int _selectedColor = Note.defaultColor;
  int _selectedPriority = Note.mediumPriority;
  bool _isPinned = false;
  bool _isSaving = false;
  bool _isPickingImage = false;
  String? _imagePath;

  bool get isEditing => widget.note != null;

  @override
  void initState() {
    super.initState();

    _titleController = TextEditingController(text: widget.note?.title ?? '');

    _contentController = TextEditingController(
      text: widget.note?.content ?? '',
    );

    _categoryId = widget.note?.categoryId;
    _imagePath = widget.note?.imagePath;
    _selectedColor = widget.note?.color ?? Note.defaultColor;
    _selectedPriority = widget.note?.priority ?? Note.mediumPriority;
    _isPinned = widget.note?.isPinned ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();

    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_isPickingImage || _isSaving) return;

    setState(() {
      _isPickingImage = true;
    });

    try {
      final path = await NoteImageService.instance.pickImage();

      if (!mounted) return;

      if (path != null) {
        setState(() {
          _imagePath = path;
        });
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể chọn hình ảnh: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPickingImage = false;
        });
      }
    }
  }

  Future<void> _saveNote() async {
    if (_isPickingImage) return;
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final noteProvider = context.read<NoteProvider>();
    final dashboard = context.read<DashboardProvider>();

    setState(() {
      _isSaving = true;
    });

    final now = DateTime.now();

    final note = Note(
      color: _selectedColor,
      priority: _selectedPriority,
      imagePath: _imagePath,
      id: widget.note?.id,
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
      categoryId: _categoryId,
      isPinned: _isPinned,
      createdAt: widget.note?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      if (isEditing) {
        await noteProvider.updateNote(note);
      } else {
        await noteProvider.addNote(note);
      }

      await dashboard.loadDashboard();

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Không thể lưu ghi chú: $error')));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final noteProvider = context.watch<NoteProvider>();

    final categories = noteProvider.categories;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Chỉnh sửa ghi chú' : 'Thêm ghi chú'),
        actions: [
          IconButton(
            onPressed: (_isSaving || _isPickingImage) ? null : _saveNote,
            icon: const Icon(Icons.check),
            tooltip: 'Lưu ghi chú',
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Tiêu đề',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Nhập tiêu đề ghi chú',
                  prefixIcon: Icon(Icons.title),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập tiêu đề';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),
              const Text(
                'Nội dung',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _contentController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 6,
                maxLines: 12,
                decoration: const InputDecoration(
                  hintText: 'Nhập nội dung ghi chú...',
                  alignLabelWithHint: true,
                ),
              ),

              const SizedBox(height: 20),
              const Text(
                'Danh mục',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),

              DropdownButtonFormField<int>(
                initialValue: categories.any((item) => item.id == _categoryId)
                    ? _categoryId
                    : null,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: [
                  const DropdownMenuItem<int>(
                    value: null,
                    child: Text('Không phân loại'),
                  ),
                  ...categories.map(
                    (category) => DropdownMenuItem<int>(
                      value: category.id,
                      child: Row(
                        children: [
                          Icon(
                            Icons.circle,
                            size: 14,
                            color: Color(category.color),
                          ),
                          const SizedBox(width: 8),
                          Text(category.name),
                        ],
                      ),
                    ),
                  ),
                ],
                onChanged: _isSaving
                    ? null
                    : (value) {
                        setState(() {
                          _categoryId = value;
                        });
                      },
              ),

              const SizedBox(height: 24),
              const Text(
                'Màu sắc ghi chú',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              NoteColorPicker(
                selectedColor: _selectedColor,
                onChanged: (value) {
                  if (_isSaving) return;
                  setState(() {
                    _selectedColor = value;
                  });
                },
              ),

              const SizedBox(height: 24),
              const Text(
                'Mức độ ưu tiên',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              NotePriorityPicker(
                selectedPriority: _selectedPriority,
                onChanged: (value) {
                  if (_isSaving) return;
                  setState(() {
                    _selectedPriority = value;
                  });
                },
              ),

              const SizedBox(height: 24),
              const Text(
                'Hình ảnh đính kèm',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              NoteImageAttachment(
                imagePath: _imagePath,
                isLoading: _isPickingImage,
                enabled: !_isSaving,
                onPick: _pickImage,
                onRemove: () {
                  setState(() {
                    _imagePath = null;
                  });
                },
              ),

              const SizedBox(height: 24),

              Card(
                child: SwitchListTile(
                  title: const Text('Ghim ghi chú'),
                  subtitle: const Text('Đưa ghi chú lên đầu danh sách'),
                  secondary: const Icon(Icons.push_pin_outlined),
                  value: _isPinned,
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          setState(() {
                            _isPinned = value;
                          });
                        },
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: (_isSaving || _isPickingImage) ? null : _saveNote,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Đang lưu...' : 'Lưu ghi chú'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
