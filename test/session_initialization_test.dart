import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_planner/database/database_helper.dart';
import 'package:smart_planner/services/task_reminder_service.dart';
import 'package:sqflite/sqflite.dart';

class _Database extends Fake implements Database {}

class _Account extends Fake implements DatabaseHelper {
  bool fail = false;
  int opens = 0;

  @override
  Future<Database> get database async {
    opens++;
    if (fail) throw StateError('open failed');
    return _Database();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  const timezone = MethodChannel('flutter_timezone');
  late _Account account;
  late TaskReminderService service;
  late List<String> calls;
  var failCleanup = false;

  setUp(() {
    calls = [];
    failCleanup = false;
    account = _Account();
    service = TaskReminderService.forDatabase(account);
    messenger.setMockMethodCallHandler(timezone, (call) async {
      calls.add('timezone');
      return 'Asia/Ho_Chi_Minh';
    });
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'cancelAll' && failCleanup) {
        throw PlatformException(code: 'cleanup_failed');
      }
      if (call.method == 'initialize') {
        throw PlatformException(code: 'invalid_icon');
      }
      return null;
    });
  });

  test('missing icon does not block account access', () async {
    await service.initializeSession();
    expect(account.opens, 1);
    expect(calls, ['cancelAll', 'timezone', 'initialize']);
  });

  test('failed cleanup disables scheduling and blocks unsafe logout', () async {
    failCleanup = true;
    await service.initializeSession();
    expect(account.opens, 1);
    await service.refreshReminder(1);
    await expectLater(service.cancelSessionNotifications(), throwsException);
    expect(calls, ['cancelAll', 'cancelAll']);
  });

  test('database errors propagate even when notifications fail', () async {
    failCleanup = true;
    account.fail = true;
    await expectLater(service.initializeSession(), throwsStateError);
    expect(account.opens, 1);
  });
}
