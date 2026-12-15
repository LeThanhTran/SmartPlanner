import 'package:material_ui/material_ui.dart';

class AccountSettings extends StatefulWidget {
  final String email;
  final Future<void> Function() onLogout;

  const AccountSettings({
    super.key,
    required this.email,
    required this.onLogout,
  });

  @override
  State<AccountSettings> createState() => _AccountSettingsState();
}

class _AccountSettingsState extends State<AccountSettings> {
  bool _isLoading = false;

  Future<void> _logout() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Xác nhận đăng xuất'),
            content: const Text(
              'Bạn có muốn đăng xuất khỏi Smart Planner không?',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop(false);
                },
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop(true);
                },
                child: const Text('Đăng xuất'),
              ),
            ],
          );
        },
      );

      if (!mounted || confirmed != true) return;

      await widget.onLogout();
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể đăng xuất. Vui lòng thử lại.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'TÀI KHOẢN',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 12),

        Card(
          elevation: 0,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                Icons.person_outline,
                color: theme.colorScheme.primary,
              ),
            ),
            title: const Text('Tài khoản của bạn'),
            subtitle: Text(widget.email),
          ),
        ),

        const SizedBox(height: 8),

        Card(
          elevation: 0,
          child: ListTile(
            leading: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.logout, color: theme.colorScheme.error),
            title: Text(
              'Đăng xuất',
              style: TextStyle(
                color: theme.colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: const Text('Thoát khỏi tài khoản hiện tại'),
            trailing: const Icon(Icons.chevron_right),
            enabled: !_isLoading,
            onTap: _isLoading ? null : _logout,
          ),
        ),

        const SizedBox(height: 24),
      ],
    );
  }
}
