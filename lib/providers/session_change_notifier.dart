import 'package:flutter/foundation.dart';

class SessionChangeNotifier extends ChangeNotifier {
  bool _disposed = false;

  bool get isDisposed => _disposed;

  @override
  void notifyListeners() {
    if (_disposed) return;

    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;

    super.dispose();
  }
}
