import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/repositories/push_notifications.dart';
import '../models/push_message.dart';
import '../providers/auth_provider.dart';
import '../providers/main_tab_provider.dart';
import '../utils/app_routes.dart';
import '../utils/push_routing.dart';

/// Reacts to push notifications for the whole app.
///
/// * A push that arrives while the app is open shows a snackbar with an
///   "Open" button (Android shows nothing by itself then).
/// * Tapping a push in the notification shade opens the right screen.
///
/// It sits in MaterialApp's `builder`, above the Navigator, so it can't use
/// Navigator.of(context). It gets the navigator and the snackbar host
/// through [navigatorKey] and [messengerKey] instead. A GlobalKey is a
/// handle to one widget's state that can be used from anywhere.
class PushMessageListener extends StatefulWidget {
  const PushMessageListener({
    super.key,
    required this.navigatorKey,
    required this.messengerKey,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final GlobalKey<ScaffoldMessengerState> messengerKey;
  final Widget child;

  @override
  State<PushMessageListener> createState() => _PushMessageListenerState();
}

class _PushMessageListenerState extends State<PushMessageListener> {
  static const _openLabel = 'Open';
  static const _fallbackText = 'New notification from Reddify';

  late final AuthProvider _auth;
  final List<StreamSubscription<PushMessage>> _subscriptions = [];

  /// A tapped push waiting for the login to be restored.
  PushMessage? _pendingTap;

  @override
  void initState() {
    super.initState();
    // context.read is fine in initState: it reads once, it doesn't watch.
    _auth = context.read<AuthProvider>();
    _auth.addListener(_openPendingTap);

    final push = context.read<PushNotifications>();
    _subscriptions
      ..add(push.foregroundMessages.listen(_showSnackBar))
      ..add(push.openedMessages.listen(_openWhenReady));
    // The push that opened the app from closed, if there was one.
    push.initialMessage().then((message) {
      if (message != null && mounted) _openWhenReady(message);
    }).catchError((Object _) {});
  }

  @override
  void dispose() {
    _auth.removeListener(_openPendingTap);
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  void _showSnackBar(PushMessage message) {
    // Pushes are for the logged-in user; ignore stray ones after logout.
    if (!_auth.isLoggedIn) return;
    final text = [message.title, message.body]
        .whereType<String>()
        .where((line) => line.isNotEmpty)
        .join('\n');
    widget.messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(text.isEmpty ? _fallbackText : text),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
          label: _openLabel,
          onPressed: () => _open(message),
        ),
      ),
    );
  }

  /// Opens [message] now if the user is logged in, or once the saved
  /// login has been restored (a cold start from a tap). If nobody turns
  /// out to be logged in, the tap is dropped.
  void _openWhenReady(PushMessage message) {
    _pendingTap = message;
    _openPendingTap();
  }

  void _openPendingTap() {
    final message = _pendingTap;
    if (message == null || _auth.isRestoring) return;
    _pendingTap = null;
    if (!_auth.isLoggedIn) return;
    // After the next frame, so the logged-in tabs are built before we
    // push a screen on top of them. A post-frame callback doesn't ask for
    // a frame by itself, so ensureVisualUpdate() asks for one (otherwise
    // an idle app would wait until something else redraws).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _open(message);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _open(PushMessage message) {
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    // Like showTab (utils/navigation.dart): back to the tabs first.
    navigator.popUntil((route) => route.isFirst);
    switch (destinationFor(message)) {
      case PushDestination.requestDetails:
        navigator.pushNamed(
          AppRoutes.requestDetails,
          arguments: message.requestId,
        );
      case PushDestination.dashboard:
        context.read<MainTabProvider>().select(AppTab.dashboard);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
