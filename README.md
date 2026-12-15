# SmartPlanner

**Nhóm 7 · Bài tập lớn môn Lập trình ứng dụng cho Mobile · Android · v1.0.0**

SmartPlanner giúp người dùng lưu ghi chú, theo dõi công việc và sắp xếp lịch trình cá nhân. Dữ liệu được lưu trên thiết bị và phân tách theo tài khoản. Firebase chỉ đồng bộ số liệu thống kê. Khi đổi thiết bị, người dùng cần lưu ý rằng ghi chú, hình ảnh và lịch trình không tự chuyển sang máy mới.

## Chức năng

- Đăng ký, đăng nhập bằng email và mật khẩu, duy trì phiên và đăng xuất.
- Tạo, sửa, ghim và tìm kiếm ghi chú theo màu sắc, hình ảnh và mức ưu tiên.
- Quản lý hạn hoàn thành, nhận thông báo nhắc việc và theo dõi tiến độ.
- Xem lịch và nhận cảnh báo khi các sự kiện trùng giờ.
- Chuyển giữa giao diện sáng và tối.

## Công nghệ và cấu trúc dự án

Ứng dụng dùng Flutter và Dart, quản lý trạng thái với Provider và ChangeNotifier. SQLite (sqflite) lưu dữ liệu cá nhân, Shared Preferences lưu tùy chọn. Firebase Authentication xác thực tài khoản và Realtime Database lưu thống kê. Table Calendar hiển thị lịch, Image Picker chọn ảnh và Flutter Local Notifications gửi nhắc nhở trên thiết bị.

| Đường dẫn | Nội dung |
| --- | --- |
| `lib/main.dart` | Khởi tạo ứng dụng và Firebase |
| `lib/models/`, `lib/database/` | Mô hình dữ liệu và truy vấn SQLite |
| `lib/providers/` | Trạng thái và vòng đời phiên người dùng |
| `lib/screens/`, `lib/widgets/` | Màn hình và thành phần giao diện |
| `lib/services/` | Xác thực, thống kê, hình ảnh và nhắc việc |
| `lib/constants/`, `lib/theme/` | Tùy chọn ghi chú và chủ đề |
| `android/`, `assets/` | Gradle Wrapper, tài nguyên Android và hình ảnh |
| `test/` | Kiểm thử phiên đăng nhập, thống kê, chủ đề và giao diện |

## Cài đặt

Cài Git, Flutter stable kèm Dart tương thích `^3.14.0`, Android SDK và JDK 17. Dùng tài khoản GitHub có quyền đọc kho riêng tư.

```sh
git clone https://github.com/LeThanhTran/SmartPlanner.git
cd SmartPlanner
flutter doctor
flutter pub get
```

## Cấu hình Firebase

1. Trong Firebase Console, chọn dự án của nhóm hoặc tạo dự án riêng. Đăng ký ứng dụng Android với mã gói `com.smartplanner.smart_planner`.
2. Bật phương thức Email/Password trong Authentication. Tạo Realtime Database và giới hạn quyền đọc, ghi tại `users/$uid/statistics` cho tài khoản đã xác thực có `auth.uid == $uid`.
3. Cài Firebase CLI, sau đó chạy các lệnh bên dưới tại thư mục gốc. Chọn đúng dự án và ứng dụng Android đã đăng ký.

```sh
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android
```

4. Kiểm tra `lib/firebase_options.dart` và `android/app/google-services.json`. Nếu thiếu tệp JSON, tải từ phần cài đặt ứng dụng Android trong Firebase Console. Giữ hai tệp này ở máy cục bộ.
5. Đối chiếu URL Realtime Database với hằng `databaseUrl` trong `lib/services/realtime_database_service.dart`. Nếu dùng dự án riêng, cập nhật hằng này trong bản làm việc của bạn trước khi chạy.

## Chạy và kiểm thử

Khởi động máy ảo hoặc kết nối thiết bị Android đã bật gỡ lỗi USB.

```sh
flutter devices
flutter run
```

Cho phép thông báo trên thiết bị để kiểm tra nhắc việc. Thử đăng nhập, mở lại ứng dụng, sau đó đăng xuất và đăng nhập bằng tài khoản khác để kiểm tra việc tách dữ liệu.

```sh
flutter analyze
flutter test
```

## Build APK

```sh
flutter build apk --release
```

APK nằm tại `build/app/outputs/flutter-apk/app-release.apk`. Cấu hình Gradle hiện dùng khóa debug cho bản release phục vụ trình diễn. Cần cấu hình khóa ký phát hành riêng trước khi phân phối chính thức.
