import 'dart:async';

import '../../models/push_message.dart';
import '../repositories/push_notifications.dart';

/// Push notifications in mock mode and in Chrome: nothing arrives by
/// itself. Tests use [emitForeground] and [emitOpened] to fake pushes,
/// and [calls] to check when start and stop ran.
class MockPushNotifications implements PushNotifications {
  MockPushNotifications({this.initial, this.failStart = false});

  /// Returned by [initialMessage] once, like a tap that opened the app.
  PushMessage? initial;

  /// Makes [start] throw, to test that a push problem never breaks login.
  final bool failStart;

  /// 'start' and 'stop', in the order they were called.
  final List<String> calls = [];

  // "broadcast" lets more than one widget listen.
  final _foreground = StreamController<PushMessage>.broadcast();
  final _opened = StreamController<PushMessage>.broadcast();

  @override
  Future<void> start() async {
    calls.add('start');
    if (failStart) throw StateError('No notifications on this device');
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
  }

  @override
  Future<PushMessage?> initialMessage() async {
    final message = initial;
    initial = null;
    return message;
  }

  @override
  Stream<PushMessage> get foregroundMessages => _foreground.stream;

  @override
  Stream<PushMessage> get openedMessages => _opened.stream;

  void emitForeground(PushMessage message) => _foreground.add(message);

  void emitOpened(PushMessage message) => _opened.add(message);
}
