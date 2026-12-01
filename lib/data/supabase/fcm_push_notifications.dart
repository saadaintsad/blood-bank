import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/push_message.dart';
import '../repositories/push_notifications.dart';

/// Push notifications through Firebase Cloud Messaging (Android only).
///
/// FCM gives each app install a "token", an address the server can send
/// to. We save it in Supabase's device_tokens table (through
/// register_device_token) for the logged-in user, and remove it on logout.
/// main.dart uses this class only in Supabase mode on Android, after
/// Firebase.initializeApp().
///
/// Why the "deprecated" token calls: firebase_messaging 17 offers a newer
/// register()/onRegistered API that gives an installation id for a
/// different "direct send" target. Our Edge Function sends with FCM HTTP v1
/// `message.token`, which needs the classic registration token, which
/// getToken() still returns. Switch both sides together if we ever move.
class FcmPushNotifications implements PushNotifications {
  FcmPushNotifications(this._client, {FirebaseMessaging? messaging})
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final SupabaseClient _client;
  final FirebaseMessaging _messaging;

  /// Listens for a new token while someone is logged in.
  StreamSubscription<String>? _tokenRefresh;

  @override
  Future<void> start() async {
    // On Android 13+ this shows the system "Allow notifications?" dialog
    // the first time. Older Android versions allow them without asking.
    final settings = await _messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return; // The user said no; don't save a token we can't use.
    }

    // ignore: deprecated_member_use
    final token = await _messaging.getToken();
    if (token != null) await _saveToken(token);

    // FCM can change the token (e.g. after the app's data is restored).
    await _tokenRefresh?.cancel();
    // ignore: deprecated_member_use
    _tokenRefresh = _messaging.onTokenRefresh.listen((newToken) {
      // Not awaited: a failed save is retried at the next login.
      _saveToken(newToken).catchError((Object _) {});
    });
  }

  @override
  Future<void> stop() async {
    await _tokenRefresh?.cancel();
    _tokenRefresh = null;
    // ignore: deprecated_member_use
    final token = await _messaging.getToken();
    if (token != null) {
      await _client.rpc(
        'remove_device_token',
        params: {'p_token': token},
      );
    }
    // A fresh token next time, so an old copy can't reach this phone.
    // ignore: deprecated_member_use
    await _messaging.deleteToken();
  }

  Future<void> _saveToken(String token) async {
    await _client.rpc('register_device_token', params: {'p_token': token});
  }

  @override
  Future<PushMessage?> initialMessage() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _toPushMessage(message);
  }

  // `where` drops pushes the app doesn't understand (null), and `cast`
  // tells Dart the rest are never null.
  @override
  Stream<PushMessage> get foregroundMessages => FirebaseMessaging.onMessage
      .map(_toPushMessage)
      .where((message) => message != null)
      .cast<PushMessage>();

  @override
  Stream<PushMessage> get openedMessages => FirebaseMessaging
      .onMessageOpenedApp
      .map(_toPushMessage)
      .where((message) => message != null)
      .cast<PushMessage>();

  static PushMessage? _toPushMessage(RemoteMessage message) {
    return PushMessage.fromData(
      message.data,
      title: message.notification?.title,
      body: message.notification?.body,
    );
  }
}
