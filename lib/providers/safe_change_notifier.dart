import 'package:flutter/foundation.dart';

/// A ChangeNotifier that ignores notifyListeners() after it is disposed.
///
/// Why: screens in the bottom navigation are rebuilt from scratch on every
/// tab change, which disposes their providers. A load that started before
/// the switch may finish afterwards and call notifyListeners() on a
/// disposed provider, which Flutter reports as an error. With this base
/// class that late call is simply skipped.
///
/// Use it like ChangeNotifier: `class MyProvider extends SafeChangeNotifier`.
class SafeChangeNotifier extends ChangeNotifier {
  bool _isDisposed = false;

  /// True once the provider has been thrown away.
  bool get isDisposed => _isDisposed;

  @override
  void notifyListeners() {
    if (_isDisposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
