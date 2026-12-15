import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';

import '../../services/notification_service.dart';
import '../../widgets/account_settings.dart';

class SettingsScreen extends StatefulWidget {
  final String? accountEmail;
  final Future<void> Function()? onLogout;

  const SettingsScreen({super.key, this.accountEmail, this.onLogout});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _service = NotificationService.instance;

  bool _busy = false;

  Future<void> _execute(Future<String> Function() action) async {
    if (_busy) return;

    setState(() {
      _busy = true;
    });

    try {
      final message = await action();

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Lỗi: $error')));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _requestPermission() async {
    await _execute(() async {
      final granted = await _service.requestNotificationPermission();

      return granted ? 'Đã cấp quyền thông báo' : 'Chưa cấp quyền thông báo';
    });
  }

  Future<void> _requestExactAlarm() async {
    await _execute(() async {
      final granted = await _service.requestExactAlarmPermission();

      return granted
          ? 'Đã cấp quyền nhắc chính xác'
          : 'Quay lại ứng dụng sau khi cấp quyền';
    });
  }

  Future<void> _testImmediate() async {
    await _execute(() async {
      if (!await _service.notificationsEnabled()) {
        return 'Vui lòng cấp quyền thông báo trước';
      }

      await _service.showNotification(
        id: 900001,
        title: 'Smart Planner',
        body: 'Thông báo thử nghiệm thành công!',
      );

      return 'Đã gửi thông báo thử nghiệm';
    });
  }

  Future<void> _testScheduled() async {
    await _execute(() async {
      if (!await _service.notificationsEnabled()) {
        return 'Vui lòng cấp quyền thông báo trước';
      }

      final exactAllowed = await _service.canScheduleExactNotifications();

      if (!exactAllowed) {
        return 'Vui lòng cấp quyền nhắc chính xác trước';
      }

      await _service.scheduleNotification(
        id: 900002,
        title: 'Nhắc nhở Smart Planner',
        body: 'Đã đến thời gian nhắc nhở thử nghiệm.',
        scheduledTime: DateTime.now().add(const Duration(seconds: 30)),
      );

      return 'Đã lập lịch thông báo sau 30 giây';
    });
  }

  Future<void> _checkPending() async {
    await _execute(() async {
      final pending = await _service.getPendingNotifications();

      return 'Có ${pending.length} thông báo đang chờ';
    });
  }

  Future<void> _cancelTest() async {
    await _execute(() async {
      await _service.cancelNotification(900001);
      await _service.cancelNotification(900002);

      return 'Đã hủy thông báo thử nghiệm';
    });
  }

  Widget _settingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        enabled: !_busy,
        onTap: _busy ? null : onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider?>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Cài đặt ứng dụng',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 12),

        if (themeProvider != null) ...[
          const Text(
            'GIAO DIỆN',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          Card(
            elevation: 0,
            child: SwitchListTile(
              secondary: Icon(
                themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: const Text('Chế độ tối'),
              subtitle: Text(
                themeProvider.isDarkMode
                    ? 'Đang sử dụng Dark Mode'
                    : 'Đang sử dụng Light Mode',
              ),
              value: themeProvider.isDarkMode,
              onChanged: (value) {
                themeProvider.setDarkMode(value);
              },
            ),
          ),

          const SizedBox(height: 16),
        ],

        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(
                  Icons.event_available,
                  size: 56,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Smart Planner',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text('Phiên bản 1.0.0'),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        if (widget.accountEmail != null && widget.onLogout != null)
          AccountSettings(
            email: widget.accountEmail!,
            onLogout: widget.onLogout!,
          ),

        const Text(
          'KIỂM THỬ THÔNG BÁO',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 12),

        if (_busy) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 12),
        ],

        _settingTile(
          icon: Icons.security,
          title: 'Cấp quyền thông báo',
          subtitle: 'Cho phép hiển thị thông báo',
          onTap: _requestPermission,
        ),

        _settingTile(
          icon: Icons.alarm,
          title: 'Cấp quyền nhắc chính xác',
          subtitle: 'Cho phép đặt lịch nhắc',
          onTap: _requestExactAlarm,
        ),

        _settingTile(
          icon: Icons.notifications_active,
          title: 'Thông báo ngay',
          subtitle: 'Gửi thông báo thử nghiệm',
          onTap: _testImmediate,
        ),

        _settingTile(
          icon: Icons.timer_outlined,
          title: 'Thông báo sau 30 giây',
          subtitle: 'Kiểm tra thông báo hẹn giờ',
          onTap: _testScheduled,
        ),

        _settingTile(
          icon: Icons.list_alt,
          title: 'Thông báo đang chờ',
          subtitle: 'Xem số thông báo đã lập lịch',
          onTap: _checkPending,
        ),

        _settingTile(
          icon: Icons.notifications_off_outlined,
          title: 'Hủy thông báo thử nghiệm',
          subtitle: 'Hủy các thông báo demo',
          onTap: _cancelTest,
        ),

        const SizedBox(height: 20),
      ],
    );
  }
}
