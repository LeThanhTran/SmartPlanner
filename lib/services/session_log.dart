import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

void sessionLog(String message) => debugPrint('[SmartPlanner] $message');

Future<T> sessionStep<T>(String step, Future<T> Function() run) async {
  sessionLog('$step start');
  try {
    final value = await run();
    sessionLog('$step ok');
    return value;
  } catch (error, stack) {
    // Native messages may contain account paths, SQL arguments or task text.
    final code = switch (error) {
      PlatformException e => e.code,
      DatabaseException e => e.getResultCode(),
      _ => null,
    };
    sessionLog('$step failed type=${error.runtimeType} code=$code\n$stack');
    rethrow;
  }
}
