import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../models/schedule.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/dashboard_provider.dart';

class ScheduleEditorScreen extends StatefulWidget {
  final Schedule? schedule;
  final DateTime? initialDay;

  const ScheduleEditorScreen({super.key, this.schedule, this.initialDay});

  @override
  State<ScheduleEditorScreen> createState() => _ScheduleEditorScreenState();
}

class _ScheduleEditorScreenState extends State<ScheduleEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;

  late DateTime _startTime;
  late DateTime _endTime;

  int? _categoryId;
  bool _isSaving = false;

  bool get isEditing => widget.schedule != null;

  @override
  void initState() {
    super.initState();

    final schedule = widget.schedule;
    final day = widget.initialDay ?? DateTime.now();

    _titleController = TextEditingController(text: schedule?.title ?? '');

    _descriptionController = TextEditingController(
      text: schedule?.description ?? '',
    );

    _locationController = TextEditingController(text: schedule?.location ?? '');

    _categoryId = schedule?.categoryId;

    _startTime =
        schedule?.startTime.toLocal() ??
        DateTime(day.year, day.month, day.day, 8);

    _endTime =
        schedule?.endTime.toLocal() ?? _startTime.add(const Duration(hours: 1));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Chọn ngày',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );

    if (date == null || !mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      helpText: 'Chọn giờ',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );

    if (time == null || !mounted) return null;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _selectStartTime() async {
    final selected = await _pickDateTime(_startTime);

    if (selected == null || !mounted) return;

    setState(() {
      _startTime = selected;

      if (!_endTime.isAfter(_startTime)) {
        _endTime = _startTime.add(const Duration(hours: 1));
      }
    });
  }

  Future<void> _selectEndTime() async {
    final selected = await _pickDateTime(_endTime);

    if (selected == null || !mounted) return;

    setState(() {
      _endTime = selected;
    });
  }

  Future<bool> _confirmConflicts(List<Schedule> conflicts) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: Colors.orange,
          size: 40,
        ),
        title: const Text('Cảnh báo trùng lịch'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Lịch trình này trùng thời gian với:'),
              const SizedBox(height: 12),
              ...conflicts.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${DateFormat('dd/MM/yyyy HH:mm').format(item.startTime.toLocal())}'
                        ' - '
                        '${DateFormat('dd/MM/yyyy HH:mm').format(item.endTime.toLocal())}',
                      ),
                    ],
                  ),
                ),
              ),
              const Text('Bạn có muốn tiếp tục lưu không?'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Vẫn lưu'),
          ),
        ],
      ),
    );

    return confirmed ?? false;
  }

  Future<void> _saveSchedule() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_endTime.isAfter(_startTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thời gian kết thúc phải sau thời gian bắt đầu'),
        ),
      );
      return;
    }

    final provider = context.read<ScheduleProvider>();
    final dashboard = context.read<DashboardProvider>();

    final schedule = Schedule(
      id: widget.schedule?.id,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      categoryId: _categoryId,
      startTime: _startTime,
      endTime: _endTime,
      location: _locationController.text.trim(),
    );

    setState(() {
      _isSaving = true;
    });

    try {
      final conflicts = provider.findConflicts(
        schedule.startTime,
        schedule.endTime,
        excludeId: schedule.id,
      );

      if (conflicts.isNotEmpty) {
        final confirmed = await _confirmConflicts(conflicts);

        if (!confirmed || !mounted) return;
      }

      if (isEditing) {
        await provider.updateSchedule(schedule);
      } else {
        await provider.addSchedule(schedule);
      }

      provider.selectDay(schedule.startTime, schedule.startTime);

      await dashboard.loadDashboard();

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể lưu lịch trình: $error')),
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
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ScheduleProvider>();
    final categories = provider.categories;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Chỉnh sửa lịch trình' : 'Thêm lịch trình'),
        actions: [
          IconButton(
            onPressed: _isSaving ? null : _saveSchedule,
            icon: const Icon(Icons.check),
            tooltip: 'Lưu lịch trình',
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _label('Tiêu đề'),

              TextFormField(
                controller: _titleController,
                enabled: !_isSaving,
                decoration: const InputDecoration(
                  hintText: 'Nhập tiêu đề lịch trình',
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
                enabled: !_isSaving,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText: 'Nhập mô tả lịch trình...',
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
              _label('Thời gian bắt đầu'),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: Text(
                    DateFormat('dd/MM/yyyy HH:mm').format(_startTime),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _isSaving ? null : _selectStartTime,
                ),
              ),

              const SizedBox(height: 20),
              _label('Thời gian kết thúc'),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.event_available),
                  title: Text(DateFormat('dd/MM/yyyy HH:mm').format(_endTime)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _isSaving ? null : _selectEndTime,
                ),
              ),

              const SizedBox(height: 20),
              _label('Địa điểm'),

              TextFormField(
                controller: _locationController,
                enabled: !_isSaving,
                decoration: const InputDecoration(
                  hintText: 'Nhập địa điểm',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _saveSchedule,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Đang lưu...' : 'Lưu lịch trình'),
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
