import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../models/task.dart';
import '../../providers/task_provider.dart';
import '../../providers/dashboard_provider.dart';

class TaskEditorScreen extends StatefulWidget {
  final Task? task;

  const TaskEditorScreen({super.key, this.task});

  @override
  State<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends State<TaskEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  int? _categoryId;
  int _priority = 1;
  int _status = 0;

  DateTime? _dueDate;

  int _reminderMinutes = 15;
  bool _loadingReminder = false;

  bool _isSaving = false;

  bool get isEditing => widget.task != null;

  static const priorities = ['Thấp', 'Trung bình', 'Cao', 'Khẩn cấp'];

  static const priorityColors = [
    Color(0xFF16A34A),
    Color(0xFFEAB308),
    Color(0xFFF97316),
    Color(0xFFDC2626),
  ];

  static const statuses = ['Chưa thực hiện', 'Đang thực hiện', 'Đã hoàn thành'];

  @override
  void initState() {
    super.initState();

    final task = widget.task;

    _titleController = TextEditingController(text: task?.title ?? '');

    _descriptionController = TextEditingController(
      text: task?.description ?? '',
    );

    _categoryId = task?.categoryId;
    _priority = task?.priority ?? 1;
    _status = task?.status ?? 0;
    _dueDate = task?.dueDate?.toLocal();

    if (task?.id != null) {
      _loadingReminder = true;
      _loadReminder();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadReminder() async {
    try {
      final minutes = await context.read<TaskProvider>().getReminderMinutes(
        widget.task!.id!,
      );

      if (!mounted) return;

      setState(() {
        _reminderMinutes = [0, 1, 5, 15, 30, 60].contains(minutes)
            ? minutes
            : 0;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _reminderMinutes = 0;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingReminder = false;
        });
      }
    }
  }

  Future<void> _selectDeadline() async {
    final now = DateTime.now();

    final initialDate = _dueDate ?? now;
    final firstDate = DateTime(2000);
    final lastDate = DateTime(2100, 12, 31);

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Chọn ngày hết hạn',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );

    if (selectedDate == null || !mounted) return;

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueDate ?? now),
      helpText: 'Chọn giờ hết hạn',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );

    if (selectedTime == null || !mounted) return;

    setState(() {
      _dueDate = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        selectedTime.hour,
        selectedTime.minute,
      );
    });
  }

  Future<void> _saveTask() async {
    if (_isSaving || _loadingReminder) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final taskProvider = context.read<TaskProvider>();
    final dashboard = context.read<DashboardProvider>();

    setState(() {
      _isSaving = true;
    });

    final task = Task(
      id: widget.task?.id,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      categoryId: _categoryId,
      priority: _priority,
      dueDate: _dueDate,
      status: _status,
      createdAt: widget.task?.createdAt ?? DateTime.now(),
    );

    try {
      if (isEditing) {
        await taskProvider.updateTask(
          task,
          reminderMinutes: _dueDate == null ? 0 : _reminderMinutes,
        );
      } else {
        await taskProvider.addTask(
          task,
          reminderMinutes: _dueDate == null ? 0 : _reminderMinutes,
        );
      }

      await dashboard.loadDashboard();

      if (!mounted) return;

      if (taskProvider.reminderWarning != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(taskProvider.reminderWarning!)));
      }

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể lưu công việc: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _label(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final categories = provider.categories;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Chỉnh sửa công việc' : 'Thêm công việc'),
        actions: [
          IconButton(
            onPressed: (_isSaving || _loadingReminder) ? null : _saveTask,
            icon: const Icon(Icons.check),
            tooltip: 'Lưu công việc',
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _label('Tiêu đề công việc'),

              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Nhập tiêu đề công việc',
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
              _label('Mô tả'),

              TextFormField(
                controller: _descriptionController,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText: 'Nhập mô tả công việc...',
                ),
              ),

              const SizedBox(height: 20),
              _label('Danh mục'),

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

              const SizedBox(height: 20),
              _label('Mức độ ưu tiên'),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(
                  priorities.length,
                  (index) => ChoiceChip(
                    label: Text(priorities[index]),
                    selected: _priority == index,
                    avatar: Icon(
                      Icons.flag,
                      color: priorityColors[index],
                      size: 18,
                    ),
                    selectedColor: priorityColors[index].withValues(
                      alpha: 0.15,
                    ),
                    onSelected: _isSaving
                        ? null
                        : (_) {
                            setState(() {
                              _priority = index;
                            });
                          },
                  ),
                ),
              ),

              const SizedBox(height: 20),
              _label('Thời hạn hoàn thành'),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.calendar_month),
                  title: Text(
                    _dueDate == null
                        ? 'Chọn ngày và giờ'
                        : DateFormat('dd/MM/yyyy HH:mm').format(_dueDate!),
                  ),
                  subtitle: const Text('Deadline'),
                  onTap: _isSaving ? null : _selectDeadline,
                  trailing: _dueDate == null
                      ? const Icon(Icons.chevron_right)
                      : IconButton(
                          tooltip: 'Xóa thời hạn',
                          onPressed: _isSaving
                              ? null
                              : () {
                                  setState(() {
                                    _dueDate = null;
                                  });
                                },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),

              const SizedBox(height: 20),
              if (_dueDate != null) ...[
                _label('Nhắc nhở trước deadline'),

                if (_loadingReminder)
                  const LinearProgressIndicator()
                else
                  DropdownButtonFormField<int>(
                    initialValue: _reminderMinutes,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.notifications_outlined),
                    ),
                    items: [0, 1, 5, 15, 30, 60]
                        .map(
                          (minutes) => DropdownMenuItem<int>(
                            value: minutes,
                            child: Text(
                              minutes == 0
                                  ? 'Không nhắc nhở'
                                  : 'Trước $minutes phút',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _isSaving
                        ? null
                        : (value) {
                            if (value == null) return;

                            setState(() {
                              _reminderMinutes = value;
                            });
                          },
                  ),

                if (_reminderMinutes > 0 && !_loadingReminder) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Nhắc lúc: ${DateFormat('dd/MM/yyyy HH:mm').format(_dueDate!.subtract(Duration(minutes: _reminderMinutes)))}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],

                const SizedBox(height: 20),
              ],

              _label('Trạng thái'),

              DropdownButtonFormField<int>(
                initialValue: _status,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.task_alt),
                ),
                items: List.generate(
                  statuses.length,
                  (index) => DropdownMenuItem<int>(
                    value: index,
                    child: Text(statuses[index]),
                  ),
                ),
                onChanged: _isSaving
                    ? null
                    : (value) {
                        if (value == null) return;

                        setState(() {
                          _status = value;
                        });
                      },
              ),

              const SizedBox(height: 28),

              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: (_isSaving || _loadingReminder) ? null : _saveTask,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Đang lưu...' : 'Lưu công việc'),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
