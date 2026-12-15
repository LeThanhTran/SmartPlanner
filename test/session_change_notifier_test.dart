import 'package:flutter_test/flutter_test.dart';
import 'package:smart_planner/providers/session_change_notifier.dart';

void main() {
  test('Provider starts active', () {
    final provider = SessionChangeNotifier();

    expect(provider.isDisposed, false);

    provider.dispose();
  });

  test('Provider is marked as disposed', () {
    final provider = SessionChangeNotifier();

    provider.dispose();

    expect(provider.isDisposed, true);
  });

  test('Disposed provider ignores notifications', () {
    final provider = SessionChangeNotifier();

    provider.dispose();

    expect(() => provider.notifyListeners(), returnsNormally);
  });
}
