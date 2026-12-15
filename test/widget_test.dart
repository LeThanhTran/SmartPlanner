import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_planner/main.dart';
import 'package:smart_planner/screens/main_screen.dart';
import 'package:smart_planner/providers/dashboard_provider.dart';
import 'package:smart_planner/providers/note_provider.dart';
import 'package:smart_planner/providers/task_provider.dart';
import 'package:smart_planner/providers/schedule_provider.dart';

void main() {
  testWidgets('Smart Planner navigation test', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => DashboardProvider()),
          ChangeNotifierProvider(create: (_) => NoteProvider()),
          ChangeNotifierProvider(create: (_) => TaskProvider()),
          ChangeNotifierProvider(create: (_) => ScheduleProvider()),
        ],
        child: const MyApp(home: MainScreen()),
      ),
    );

    expect(find.text('Smart Planner'), findsOneWidget);
    expect(find.text('Xin chào!'), findsOneWidget);

    await tester.tap(find.text('Ghi chú').last);
    await tester.pumpAndSettle();

    expect(find.text('Chưa có ghi chú nào'), findsOneWidget);

    await tester.tap(find.text('Công việc').last);
    await tester.pumpAndSettle();

    expect(find.text('Chưa có công việc nào'), findsOneWidget);

    await tester.tap(find.text('Lịch').last);
    await tester.pumpAndSettle();

    expect(find.text('Hôm nay'), findsOneWidget);
    expect(find.text('0 lịch trình'), findsOneWidget);

    await tester.tap(find.text('Cài đặt').last);
    await tester.pumpAndSettle();

    expect(find.text('Cài đặt ứng dụng'), findsOneWidget);
  });
}
