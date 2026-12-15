// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

import '../../models/schedule.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../widgets/schedule_card.dart';

import 'schedule_editor_screen.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  Future<void> _openEditor(BuildContext context, {Schedule? schedule}) async {
    final provider = context.read<ScheduleProvider>();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ScheduleEditorScreen(
          schedule: schedule,
          initialDay: provider.selectedDay,
        ),
      ),
    );
  }

  Future<void> _deleteSchedule(BuildContext context, Schedule schedule) async {
    final provider = context.read<ScheduleProvider>();
    final dashboard = context.read<DashboardProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa lịch trình'),
        content: Text('Bạn có chắc muốn xóa "${schedule.title}" không?'),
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

    if (confirmed != true || schedule.id == null || !context.mounted) {
      return;
    }

    try {
      await provider.deleteSchedule(schedule.id!);
      await dashboard.loadDashboard();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Đã xóa lịch trình')));
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Không thể xóa: $error')));
    }
  }

  String _formatDay(DateTime day) {
    const weekdays = [
      'Thứ Hai',
      'Thứ Ba',
      'Thứ Tư',
      'Thứ Năm',
      'Thứ Sáu',
      'Thứ Bảy',
      'Chủ Nhật',
    ];

    return '${weekdays[day.weekday - 1]}, '
        '${DateFormat('dd/MM/yyyy').format(day)}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ScheduleProvider>();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: 'add_schedule',
        tooltip: 'Thêm lịch trình',
        onPressed: provider.isLoading || provider.errorMessage != null
            ? null
            : () => _openEditor(context),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(child: _buildContent(context, provider)),
    );
  }

  Widget _buildContent(BuildContext context, ScheduleProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Không thể tải lịch trình'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: provider.loadSchedules,
              child: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }

    final schedules = provider.selectedDaySchedules;
    final colors = Theme.of(context).colorScheme;
    final primaryColor = colors.primary;
    final textColor = colors.onSurface;

    return RefreshIndicator(
      onRefresh: () async {
        await provider.loadSchedules();

        if (context.mounted) {
          await context.read<DashboardProvider>().loadDashboard();
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${provider.totalSchedules} lịch trình',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: provider.goToToday,
                icon: const Icon(Icons.today),
                label: const Text('Hôm nay'),
              ),
            ],
          ),
          const SizedBox(height: 4),

          Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: legacy.Material(
                color: Colors.transparent,
                child: TableCalendar<Schedule>(
                  firstDay: DateTime.utc(2000, 1, 1),
                  lastDay: DateTime.utc(2100, 12, 31),
                  focusedDay: provider.focusedDay,
                  startingDayOfWeek: StartingDayOfWeek.monday,

                  calendarFormat: CalendarFormat.month,

                  selectedDayPredicate: (day) {
                    return isSameDay(provider.selectedDay, day);
                  },

                  eventLoader: provider.getSchedulesForDay,

                  onDaySelected: (selected, focused) {
                    provider.selectDay(selected, focused);
                  },

                  onPageChanged: provider.changeFocusedDay,

                  rowHeight: 34,
                  daysOfWeekHeight: 22,

                  headerStyle: HeaderStyle(
                    titleCentered: true,
                    leftChevronIcon: Icon(Icons.chevron_left, color: textColor),
                    rightChevronIcon: Icon(
                      Icons.chevron_right,
                      color: textColor,
                    ),
                    headerPadding: const EdgeInsets.symmetric(vertical: 0),
                    leftChevronPadding: const EdgeInsets.all(4),
                    rightChevronPadding: const EdgeInsets.all(4),
                    formatButtonVisible: false,
                    titleTextFormatter: (date, locale) {
                      return 'Tháng ${date.month}, ${date.year}';
                    },
                    titleTextStyle: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  calendarStyle: CalendarStyle(
                    outsideDaysVisible: false,
                    defaultTextStyle: TextStyle(color: textColor),
                    weekendTextStyle: TextStyle(color: textColor),
                    selectedTextStyle: TextStyle(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                    todayTextStyle: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                    ),
                    disabledTextStyle: TextStyle(
                      color: colors.onSurface.withValues(alpha: 0.35),
                    ),
                    selectedDecoration: BoxDecoration(
                      color: primaryColor,
                      shape: BoxShape.circle,
                    ),
                    todayDecoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    markerDecoration: BoxDecoration(
                      color: primaryColor,
                      shape: BoxShape.circle,
                    ),
                    markersMaxCount: 3,
                  ),

                  calendarBuilders: CalendarBuilders(
                    dowBuilder: (context, day) {
                      const labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

                      return Center(
                        child: Text(
                          labels[day.weekday - 1],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: day.weekday == 7 ? colors.error : textColor,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: Text(
                  _formatDay(provider.selectedDay),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text('${schedules.length} sự kiện'),
            ],
          ),

          const SizedBox(height: 6),

          if (schedules.isEmpty)
            Card(
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Icon(
                      Icons.event_note_outlined,
                      size: 36,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Không có lịch trình trong ngày',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    const Text('Nhấn dấu + để thêm lịch trình'),
                  ],
                ),
              ),
            )
          else
            ...schedules.map(
              (schedule) => ScheduleCard(
                schedule: schedule,
                category: provider.getCategoryById(schedule.categoryId),
                hasConflict: provider
                    .findConflicts(
                      schedule.startTime,
                      schedule.endTime,
                      excludeId: schedule.id,
                    )
                    .isNotEmpty,
                onTap: () => _openEditor(context, schedule: schedule),
                onDelete: () => _deleteSchedule(context, schedule),
              ),
            ),
        ],
      ),
    );
  }
}
