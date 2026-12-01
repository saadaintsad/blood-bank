import '../../models/push_message.dart';

/// Push notifications on this device.
///
/// On an Android phone in Supabase mode this is FcmPushNotifications
/// (Firebase Cloud Messaging). Everywhere else (Chrome, mock mode, tests)
/// it is MockPushNotifications, which receives nothing.
abstract class PushNotifications {
  /// Called after login, sign-up or a restored session. Asks for
  /// permission to show notifications (Android 13+), then saves this
  /// device's token for the logged-in user so the server can reach it.
  Future<void> start();

  /// Called on logout, while the user is still logged in, so this phone
  /// stops getting the user's pushes.
  Future<void> stop();

  /// The push the user tapped to open the app from closed, if any.
  Future<PushMessage?> initialMessage();

  /// Pushes that arrive while the app is open on screen. Android doesn't
  /// show these by itself, so the app shows a snackbar.
  Stream<PushMessage> get foregroundMessages;

  /// Pushes the user tapped while the app was in the background.
  Stream<PushMessage> get openedMessages;
}
