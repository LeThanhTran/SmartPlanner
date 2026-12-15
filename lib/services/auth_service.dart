import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Nguoi dung dang dang nhap.
  User? get currentUser => _auth.currentUser;

  // Kiem tra trang thai dang nhap.
  bool get isLoggedIn => currentUser != null;

  // Theo doi thay doi trang thai xac thuc.
  Stream<User?> authStateChanges() {
    return _auth.authStateChanges();
  }

  // Dang ky tai khoan bang email va mat khau.
  Future<UserCredential> register({
    required String email,
    required String password,
  }) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Dang nhap bang email va mat khau.
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Dang xuat tai khoan.
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Chuyen loi Firebase thanh thong bao tieng Viet.
  static String getErrorMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Email không hợp lệ.';

        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email hoặc mật khẩu không chính xác.';

        case 'email-already-in-use':
          return 'Email này đã được đăng ký.';

        case 'weak-password':
          return 'Mật khẩu quá yếu. Vui lòng nhập ít nhất 6 ký tự.';

        case 'user-disabled':
          return 'Tài khoản đã bị vô hiệu hóa.';

        case 'operation-not-allowed':
          return 'Phương thức xác thực chưa được bật.';

        case 'network-request-failed':
          return 'Không có kết nối mạng. Vui lòng thử lại.';

        case 'too-many-requests':
          return 'Quá nhiều yêu cầu. Vui lòng thử lại sau.';

        default:
          return 'Xác thực thất bại. Vui lòng thử lại.';
      }
    }

    return 'Đã xảy ra lỗi. Vui lòng thử lại.';
  }
}
