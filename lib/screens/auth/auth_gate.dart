import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../services/auth_service.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class AuthGate extends StatefulWidget {
  final Widget Function(User user) authenticatedBuilder;

  const AuthGate({super.key, required this.authenticatedBuilder});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final AuthService _authService = AuthService.instance;

  late Stream<User?> _authStream;

  bool _showRegister = false;

  @override
  void initState() {
    super.initState();
    _authStream = _authService.authStateChanges();
  }

  void _openRegister() {
    setState(() {
      _showRegister = true;
    });
  }

  void _openLogin() {
    setState(() {
      _showRegister = false;
    });
  }

  void _retry() {
    setState(() {
      _authStream = _authService.authStateChanges();
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, snapshot) {
        // Xu ly loi xac thuc.
        if (snapshot.hasError) {
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Không thể kiểm tra trạng thái đăng nhập.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _retry,
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        // Cho Firebase khoi phuc phien dang nhap.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 20),
                  Text('Smart Planner'),
                  SizedBox(height: 8),
                  Text('Đang kiểm tra đăng nhập...'),
                ],
              ),
            ),
          );
        }

        // Da dang nhap.
        final user = snapshot.data;

        if (user != null) {
          _showRegister = false;
          return KeyedSubtree(
            key: ValueKey(user.uid),
            child: widget.authenticatedBuilder(user),
          );
        }

        // Chua dang nhap.
        return _showRegister
            ? RegisterScreen(onLogin: _openLogin)
            : LoginScreen(onRegister: _openRegister);
      },
    );
  }
}
